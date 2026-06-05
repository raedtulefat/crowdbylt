module Crowdbylt
  class CallbackEvent < ApplicationRecord
    STATES = %w[
      queued
      received
      planning
      reviewing_plan
      building
      reviewing_changes
      under_review
      staging_ready
      failed
    ].freeze

    belongs_to :build_run

    validates :state, presence: true, inclusion: { in: STATES }
    validates :payload, presence: true
  end
end
