module Crowdbylt
  class ResultVote < ApplicationRecord
    VOTES = %w[accept].freeze

    belongs_to :build_run

    validates :user_gid, :vote, presence: true
    validates :vote, inclusion: { in: VOTES }
    validates :user_gid, uniqueness: { scope: :build_run_id }
  end
end
