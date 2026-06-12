module Crowdbylt
  class ReleaseCandidate < ApplicationRecord
    STATUSES = %w[ready deployed superseded failed].freeze

    belongs_to :build_card

    validates :status, :accepted_at, presence: true
    validates :status, inclusion: { in: STATUSES }
  end
end
