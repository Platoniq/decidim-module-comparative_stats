# frozen_string_literal: true

require "spec_helper"

module Decidim::ComparativeStats
  describe SnapshotJob do
    let!(:endpoint) { create(:endpoint) }
    let!(:inactive) { create(:endpoint, active: false) }
    let(:metrics) { instance_double(GlobalMetrics, counts: { "users" => 1 }) }

    before do
      Schedule.delete_all # creating the endpoints above already started the chain
      allow(Endpoint).to receive(:active).and_return(Endpoint.where(id: endpoint.id))
    end

    around do |example|
      original = ActiveJob::Base.queue_adapter
      ActiveJob::Base.queue_adapter = :test
      example.run
      ActiveJob::Base.queue_adapter = original
    end

    describe "#perform" do
      it "reads the counts of every active endpoint" do
        allow(GlobalMetrics).to receive(:new).and_return(metrics)
        described_class.perform_now
        expect(GlobalMetrics).to have_received(:new).with(endpoint).once
      end

      it "schedules the next run for tomorrow at the snapshot hour" do
        allow(GlobalMetrics).to receive(:new).and_return(metrics)
        expect { described_class.perform_now }.to have_enqueued_job(described_class)
          .at(Time.zone.tomorrow.beginning_of_day + Decidim::ComparativeStats.snapshot_hour.hours)
      end

      it "keeps the chain going when an endpoint fails" do
        allow(GlobalMetrics).to receive(:new).and_raise(StandardError, "boom")
        expect { described_class.perform_now }.to have_enqueued_job(described_class)
      end
    end

    describe ".ensure_scheduled" do
      it "enqueues only one run however often it is called" do
        expect { 3.times { described_class.ensure_scheduled } }.to have_enqueued_job(described_class).once
      end

      it "schedules again when the planned run was lost" do
        described_class.ensure_scheduled
        travel 2.days
        expect { described_class.ensure_scheduled }.to have_enqueued_job(described_class)
      end

      it "does nothing when disabled" do
        allow(Decidim::ComparativeStats).to receive(:schedule_snapshots).and_return(false)
        expect { described_class.ensure_scheduled }.not_to have_enqueued_job(described_class)
      end

      it "never raises" do
        allow(described_class).to receive(:set).and_raise(StandardError, "no queue backend")
        expect { described_class.ensure_scheduled }.not_to raise_error
      end
    end

    it "is started when an endpoint is created" do
      Schedule.delete_all
      expect { create(:endpoint) }.to have_enqueued_job(described_class)
    end
  end
end
