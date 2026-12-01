# frozen_string_literal: true

require "faraday"
require "faraday_middleware"
require "digest"

module Decidim
  module ComparativeStats
    # Global counts (users, comments, proposals...) of a remote Decidim, whatever its version.
    #
    # Up to 0.30 Decidim has the Metrics API (`metrics`), with counts and a daily history. 0.31 removed it
    # (decidim/decidim#14387); there only the homepage statistics are left (`organization { stats }`), with
    # no history. These queries are sent as plain JSON, without the local schema check of ApiFetcher, because
    # the local schema only has one of the two fields.
    #
    # Every fetch of current counts is also stored as a daily Snapshot, so endpoints without a metrics
    # history (0.31+) get a timeline that grows from the day they are first read.
    class GlobalMetrics
      METRICS_QUERY = "{ metrics { name count } }"
      HISTORY_QUERY = "{ metrics { name history { key value } } }"
      STATS_QUERY = "{ organization { stats { key value } } }"
      OLD_STATS_QUERY = "{ organization { stats { name value } } }" # before 0.31 the key was called name
      # 0.31 statistic keys whose name differs from the old metric name
      RENAMED = { "processes" => "participatory_processes", "likes" => "endorsements" }.freeze

      def initialize(endpoint)
        @endpoint = endpoint
      end

      attr_reader :endpoint

      # { "users" => 120, "comments" => 45, ... }
      def counts
        @counts ||= begin
          counts = metric_counts || stat_counts || {}
          record(counts)
          SnapshotJob.ensure_scheduled if counts.any?
          counts
        end
      end

      # { "users" => { "2026-01-01" => 100, ... }, ... }
      def history
        @history ||= metric_history.presence || snapshot_history
      end

      private

      def metric_counts
        metrics = post(METRICS_QUERY)&.dig("metrics")
        return if metrics.blank?

        metrics.to_h { |m| [m["name"], m["count"].to_i] }
      end

      def stat_counts
        stats = post(STATS_QUERY)&.dig("organization", "stats") || post(OLD_STATS_QUERY)&.dig("organization", "stats")
        return if stats.blank?

        stats.compact.to_h do |s|
          name = (s["key"] || s["name"]).to_s.delete_suffix("_count")
          [RENAMED.fetch(name, name), s["value"].to_i]
        end
      end

      def metric_history
        metrics = post(HISTORY_QUERY)&.dig("metrics")
        return if metrics.blank?

        metrics.to_h { |m| [m["name"], (m["history"] || []).to_h { |h| [h["key"], h["value"].to_i] }] }
      end

      def snapshot_history
        counts # makes sure today is recorded
        return {} unless endpoint.respond_to?(:snapshots)

        endpoint.snapshots.order(:date).each_with_object({}) do |s, h|
          (h[s.name] ||= {})[s.date.iso8601] = s.value
        end
      end

      def record(counts)
        return if counts.empty? || !endpoint.is_a?(Endpoint) || !endpoint.persisted?

        today = Time.zone.today
        now = Time.current
        Snapshot.upsert_all( # rubocop:disable Rails/SkipsModelValidations -- plain counts, unique index guards duplicates
          counts.map { |name, value| { decidim_comparative_stats_endpoint_id: endpoint.id, name:, value:, date: today, created_at: now, updated_at: now } },
          unique_by: :index_comparative_stats_snapshots_unique
        )
      end

      # The `data` of a GraphQL answer, or nil if the request failed or the API does not know the field
      def post(query)
        body = Rails.cache.fetch("comparative_stats/global_metrics/#{Digest::SHA256.hexdigest(endpoint.endpoint.to_s + query)}",
                                 expires_in: Decidim::ComparativeStats.stats_cache_expiration_time, skip_nil: true) do
          response = connection.post(endpoint.endpoint, { query: }.to_json, "Content-Type" => "application/json")
          JSON.parse(response.body) if response.success?
        end
        return if body.blank? || body["errors"].present?

        body["data"]
      rescue Faraday::Error, JSON::ParserError
        nil
      end

      def connection
        @connection ||= Faraday.new(request: { open_timeout: 10, timeout: 20 }) do |conn|
          conn.use FaradayMiddleware::FollowRedirects, standards_compliant: true
          conn.adapter Faraday::Adapter::NetHttp
        end
      end
    end
  end
end
