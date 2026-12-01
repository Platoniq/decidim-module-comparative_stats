# frozen_string_literal: true

require "spec_helper"

module Decidim::ComparativeStats
  describe MetricPiechartsCell, type: :cell do
    controller Decidim::ApplicationController

    subject { cell("decidim/comparative_stats/metric_piecharts", model).call }

    let(:model) do
      [double(global_metrics: double(counts: { "users" => 5, "comments" => 3 }), name: "Example endpoint")]
    end

    it "renders a chart per metric" do
      expect(subject).to have_css("#pie_chart_users")
      expect(subject).to have_css("#pie_chart_comments")
    end

    it "titles the charts" do
      expect(subject).to have_content("Registered users")
    end
  end
end
