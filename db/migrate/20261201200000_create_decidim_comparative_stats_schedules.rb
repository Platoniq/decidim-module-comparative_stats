# frozen_string_literal: true

class CreateDecidimComparativeStatsSchedules < ActiveRecord::Migration[7.0]
  def change
    # when the self-scheduling SnapshotJob is planned to run next (one row), so it is queued only once
    create_table :decidim_comparative_stats_schedules do |t|
      t.string :name, null: false, index: { unique: true }
      t.datetime :next_run_at
      t.timestamps
    end
  end
end
