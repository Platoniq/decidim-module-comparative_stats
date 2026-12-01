# frozen_string_literal: true

require "decidim/comparative_stats/admin"
require "decidim/comparative_stats/engine"
require "decidim/comparative_stats/admin_engine"
require "chartkick"

module Decidim
  # This namespace holds the logic of the `ComparativeStats` component. This component
  # allows users to create comparative_stats in a participatory space.
  module ComparativeStats
    include ActiveSupport::Configurable

    autoload :ApiFetcher, "decidim/comparative_stats/api_fetcher"
    autoload :CachedHTTPAdapter, "decidim/comparative_stats/cached_http_adapter"
    autoload :GlobalMetrics, "decidim/comparative_stats/global_metrics"
    autoload :LocalSchemaClient, "decidim/comparative_stats/local_schema_client"

    # Sets the expiration time for the statistic data.
    config_accessor :stats_cache_expiration_time do
      24.hours
    end

    # Record the global counts of every endpoint once a day with a self-scheduling job (SnapshotJob), for the
    # "Global stats timeline" of Decidim 0.31+ endpoints. Needs a persistent ActiveJob backend (e.g. Sidekiq).
    # Set to false to use cron and the decidim_comparative_stats:snapshot task instead.
    config_accessor :schedule_snapshots do
      true
    end

    # Hour of the day (server time zone) for the daily snapshot
    config_accessor :snapshot_hour do
      3
    end
  end
end
