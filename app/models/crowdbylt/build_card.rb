module Crowdbylt
  class BuildCard < ApplicationRecord
    STATUSES = %w[
      submitted
      received
      planning
      reviewing_plan
      building
      bylding
      reviewing_changes
      awaiting_acceptance
      merge_checking
      conflict_resolution
      release_review
      release_candidate
      reviewing
      voting
      staging
      accepted
      deploying
      completed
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
      "staging_ready" => "staging",
      "bylding" => "building"
    }.freeze

    ACTIVE_WORKFLOW_STATUSES = %w[
      planning
      reviewing_plan
      building
      bylding
      reviewing_changes
      awaiting_acceptance
      merge_checking
      conflict_resolution
      release_review
    ].freeze

    QUEUED_STATUSES = %w[received submitted voting].freeze

    has_many :pre_build_votes, dependent: :destroy
    has_many :build_runs, dependent: :destroy
    has_many :result_votes, through: :build_runs
    has_many :callback_events, through: :build_runs
    has_many :agent_runs, dependent: :destroy
    has_many :status_events, dependent: :destroy
    has_many :preview_containers, dependent: :destroy
    has_many :release_candidates, dependent: :destroy

    before_validation :normalize_status

    validates :title, :description, :status, :submitter_gid, presence: true
    validates :status, inclusion: { in: STATUSES }
    validates :priority_mode, inclusion: { in: %w[queued highest] }, allow_nil: true

    def self.normalize_status(status)
      STATUS_ALIASES.fetch(status.to_s, status.to_s)
    end

    def active_workflow?
      ACTIVE_WORKFLOW_STATUSES.include?(self.class.normalize_status(status))
    end

    def terminal_workflow?
      %w[accepted rejected completed failed shipped deleted].include?(self.class.normalize_status(status))
    end

    private

    def normalize_status
      self.status = self.class.normalize_status(status)
    end
  end
end
