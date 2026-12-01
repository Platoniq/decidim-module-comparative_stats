# frozen_string_literal: true

require "spec_helper"

module Decidim::ComparativeStats
  describe GlobalMetrics do
    subject { described_class.new(endpoint) }

    let(:url) { "http://example.org/api" }
    let(:no_metrics) { { errors: [{ message: "Field 'metrics' doesn't exist on type 'Query'" }] } }
    let(:endpoint) { create(:endpoint, endpoint: url) }

    def answer(data)
      { status: 200, body: data.to_json, headers: { "Content-Type" => "application/json" } }
    end

    def query(text)
      ->(req) { JSON.parse(req.body)["query"] == text }
    end

    before { Rails.cache.clear }

    context "when the endpoint has the Metrics API (Decidim 0.30 and older)" do
      before do
        stub_request(:post, url).with(&query(described_class::METRICS_QUERY))
                                .to_return(answer(data: { metrics: [{ name: "users", count: 7 }, { name: "comments", count: 2 }] }))
        stub_request(:post, url).with(&query(described_class::HISTORY_QUERY))
                                .to_return(answer(data: { metrics: [{ name: "users", history: [{ key: "2020-01-01", value: 5 }, { key: "2020-01-02", value: 7 }] }] }))
      end

      it "returns the metric counts" do
        expect(subject.counts).to eq("users" => 7, "comments" => 2)
      end

      it "returns the metric history" do
        expect(subject.history).to eq("users" => { "2020-01-01" => 5, "2020-01-02" => 7 })
      end
    end

    context "when the endpoint has no Metrics API (Decidim 0.31+)" do
      before do
        stub_request(:post, url).with(&query(described_class::METRICS_QUERY)).to_return(answer(no_metrics))
        stub_request(:post, url).with(&query(described_class::HISTORY_QUERY)).to_return(answer(no_metrics))
        stub_request(:post, url).with(&query(described_class::STATS_QUERY))
                                .to_return(answer(data: { organization: { stats: [{ key: "users_count", value: 9 }, { key: "processes_count", value: 3 }] } }))
      end

      it "returns the homepage statistics under the metric names" do
        expect(subject.counts).to eq("users" => 9, "participatory_processes" => 3)
      end

      it "stores a snapshot of today, once per day" do
        expect { subject.counts }.to change(Snapshot, :count).by(2)
        expect { described_class.new(endpoint).counts }.not_to change(Snapshot, :count)
      end

      it "builds the history from the snapshots" do
        create(:snapshot, endpoint:, name: "users", date: Date.new(2026, 1, 1), value: 4)
        expect(subject.history["users"]).to eq("2026-01-01" => 4, Time.zone.today.iso8601 => 9)
      end
    end

    context "when the endpoint is a Decidim 0.27-0.30 without computed metrics" do
      before do
        stub_request(:post, url).with(&query(described_class::METRICS_QUERY)).to_return(answer(data: { metrics: [] }))
        stub_request(:post, url).with(&query(described_class::STATS_QUERY))
                                .to_return(answer(errors: [{ message: "Field 'key' doesn't exist on type 'Statistic'" }]))
        stub_request(:post, url).with(&query(described_class::OLD_STATS_QUERY))
                                .to_return(answer(data: { organization: { stats: [{ name: "users_count", value: 11 }] } }))
      end

      it "uses the old statistics field" do
        expect(subject.counts).to eq("users" => 11)
      end
    end

    context "when the endpoint is down" do
      before { stub_request(:post, url).to_raise(Faraday::ConnectionFailed) }

      it "returns no counts and does not raise" do
        expect(subject.counts).to eq({})
        expect(subject.history).to eq({})
      end
    end
  end
end
