module Crowdbylt
  class BuildCard < ApplicationRecord
    STATUSES = %w[
      submitted
      received
      planning
      reviewing_plan
      bylding
      reviewing_changes
      reviewing
      voting
      staging
      accepted
      deploying
      needs_refinement
      rejected
      failed
      shipped
      deleted
    ].freeze

    STATUS_ALIASES = {
      "under_review" => "reviewing",
      "buildable" => "voting",
      "queued" => "deploying",
      "building" => "bylding",
      "staging_ready" => "staging"
    }.freeze

    has_many :pre_build_votes, dependent: :destroy
    has_many :build_runs, dependent: :destroy
    has_many :result_votes, through: :build_runs
    has_many :callback_events, through: :build_runs

    before_validation :normalize_status

    validates :title, :description, :status, :submitter_gid, presence: true
    validates :status, inclusion: { in: STATUSES }

    def self.normalize_status(status)
      STATUS_ALIASES.fetch(status.to_s, status.to_s)
    end

    private

    def normalize_status
      self.status = self.class.normalize_status(status)
    end
  end
end
