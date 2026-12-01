# frozen_string_literal: true

namespace :decidim_comparative_stats do
  desc "Stores today's global counts of every active endpoint (run daily, e.g. from cron, for the Global stats timeline of Decidim 0.31+ endpoints)"
  task snapshot: :environment do
    Decidim::ComparativeStats::Endpoint.active.find_each do |endpoint|
      counts = endpoint.global_metrics.counts
      puts "#{endpoint.name || endpoint.endpoint}: #{counts.size} counts"
    end
  end
end
