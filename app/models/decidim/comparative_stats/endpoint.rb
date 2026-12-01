# frozen_string_literal: true

module Decidim::ComparativeStats
  class Endpoint < ApplicationRecord
    include Decidim::Traceable
    include Decidim::Loggable

    self.table_name = "decidim_comparative_stats_endpoints"

    belongs_to :organization, foreign_key: :decidim_organization_id, class_name: "Decidim::Organization"
    has_many :snapshots, foreign_key: :decidim_comparative_stats_endpoint_id, class_name: "Decidim::ComparativeStats::Snapshot", dependent: :delete_all

    scope :active, -> { where(active: true) }

    after_create_commit { SnapshotJob.ensure_scheduled }

    def api
      @api ||= ApiFetcher.new endpoint
    end

    def global_metrics
      @global_metrics ||= GlobalMetrics.new(self)
    end

    def self.log_presenter_class_for(_log)
      Decidim::ComparativeStats::AdminLog::EndpointPresenter
    end
  end
end
