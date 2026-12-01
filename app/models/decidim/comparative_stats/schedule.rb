# frozen_string_literal: true

module Decidim::ComparativeStats
  # When a self-scheduling job (SnapshotJob) runs next, so it is queued only once.
  class Schedule < ApplicationRecord
    self.table_name = "decidim_comparative_stats_schedules"
  end
end
