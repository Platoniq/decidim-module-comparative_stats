# frozen_string_literal: true

module Decidim::ComparativeStats
  # Daily copy of an endpoint's global counts (see GlobalMetrics), the history of endpoints whose API has none.
  class Snapshot < ApplicationRecord
    self.table_name = "decidim_comparative_stats_snapshots"

    belongs_to :endpoint, foreign_key: :decidim_comparative_stats_endpoint_id, class_name: "Decidim::ComparativeStats::Endpoint"
  end
end
