# frozen_string_literal: true

require "spec_helper"

module Decidim::ComparativeStats
  describe MetricTimelinesCell, type: :cell do
    controller Decidim::ApplicationController

    subject { cell("decidim/comparative_stats/metric_timelines", model).call }

    let(:model) do
      [double(global_metrics: double(history: { "users" => { "2020-01-01" => 4 } }), name: "Example endpoint")]
    end

    it "renders the cell" do
      expect(subject).to have_css("#line_chart_users")
    end
  end
end
