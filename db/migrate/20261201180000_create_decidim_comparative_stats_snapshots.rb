# frozen_string_literal: true

class CreateDecidimComparativeStatsSnapshots < ActiveRecord::Migration[7.0]
  def change
    create_table :decidim_comparative_stats_snapshots do |t|
      t.references :decidim_comparative_stats_endpoint, null: false, foreign_key: { to_table: :decidim_comparative_stats_endpoints, on_delete: :cascade },
                                                        index: { name: "index_comparative_stats_snapshots_endpoint" }
      t.string :name, null: false
      t.date :date, null: false
      t.integer :value, null: false
      t.timestamps
    end
    add_index :decidim_comparative_stats_snapshots, [:decidim_comparative_stats_endpoint_id, :name, :date],
              unique: true, name: "index_comparative_stats_snapshots_unique"

    # when the self-scheduling SnapshotJob is planned to run next (one row), so it is queued only once
    create_table :decidim_comparative_stats_schedules do |t|
      t.string :name, null: false, index: { unique: true }
      t.datetime :next_run_at
      t.timestamps
    end
  end
end
