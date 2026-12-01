# frozen_string_literal: true

module Decidim
  module ComparativeStats
    class MetricTimelinesCell < MetricPiechartsCell
      # { "users" => [{ name: "Endpoint A", data: { "2026-01-01" => 100, ... } }, ...], ... }
      def metrics
        history = {}
        endpoints.each do |endpoint|
          endpoint.global_metrics.history.each do |name, data|
            (history[name] ||= []) << { name: endpoint.name, data: }
          end
        end
        history
      end
    end
  end
end
