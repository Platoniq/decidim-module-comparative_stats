# frozen_string_literal: true

module Decidim
  module ComparativeStats
    class MetricPiechartsCell < Decidim::ViewModel
      include Chartkick::Helper

      def show
        return unless model

        render :show
      end

      def endpoints
        model
      end

      # Metric names come from the old Metrics API (users, comments...) or from 0.31 statistics (*_count)
      def title(name)
        t("decidim.comparative_stats.metrics.#{name}.title",
          default: [:"decidim.metrics.#{name}.title", :"decidim.statistics.#{name}_count", name.to_s.humanize])
      end

      # { "users" => { "Endpoint A" => 120, "Endpoint B" => 80 }, ... }
      def metrics
        metrics = {}
        endpoints.each do |endpoint|
          endpoint.global_metrics.counts.each do |name, count|
            (metrics[name] ||= {})[endpoint.name] = count
          end
        end
        metrics
      end
    end
  end
end
