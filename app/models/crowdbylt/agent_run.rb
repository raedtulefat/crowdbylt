module Crowdbylt
  class AgentRun < ApplicationRecord
    STATUSES = %w[running completed failed].freeze

    belongs_to :build_card
    belongs_to :build_run, optional: true

    validates :prompt_mode, :status, :started_at, presence: true
    validates :status, inclusion: { in: STATUSES }
  end
end
