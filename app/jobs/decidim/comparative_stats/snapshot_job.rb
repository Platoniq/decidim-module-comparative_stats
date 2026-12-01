# frozen_string_literal: true

module Decidim
  module ComparativeStats
    # Records today's global counts of every active endpoint (see GlobalMetrics), then schedules itself for
    # the next day. This builds the "Global stats timeline" of endpoints whose API has no history (Decidim
    # 0.31+) without any cron setup: the chain is started when an endpoint is added or a graph is shown, and
    # started again the same way if a queued run is ever lost.
    class SnapshotJob < Decidim::ApplicationJob
      queue_as :default

      class << self
        # Enqueues the next daily run unless one is already planned. Safe to call often: one UPDATE, atomic,
        # so concurrent processes queue it only once. If a planned run is lost, the next call after that time
        # plans a new one.
        def ensure_scheduled
          return unless Decidim::ComparativeStats.schedule_snapshots

          next_run = Time.zone.tomorrow.beginning_of_day + Decidim::ComparativeStats.snapshot_hour.hours
          set(wait_until: next_run).perform_later if claim(next_run)
        rescue StandardError => e # a missing queue backend must never break a page
          Rails.logger.warn("[comparative_stats] could not schedule the daily snapshot: #{e.message}")
        end

        private

        def claim(next_run)
          now = Time.current
          Schedule.insert_all([{ name: "snapshot", next_run_at: nil, created_at: now, updated_at: now }], unique_by: :name) # rubocop:disable Rails/SkipsModelValidations
          Schedule.where(name: "snapshot")
                  .where("next_run_at IS NULL OR next_run_at < ?", next_run)
                  .update_all(next_run_at: next_run, updated_at: now) == 1 # rubocop:disable Rails/SkipsModelValidations
        end
      end

      def perform
        Endpoint.active.find_each do |endpoint|
          endpoint.global_metrics.counts
        rescue StandardError => e
          Rails.logger.warn("[comparative_stats] snapshot of #{endpoint.endpoint} failed: #{e.message}")
        end
      ensure
        self.class.ensure_scheduled
      end
    end
  end
end
