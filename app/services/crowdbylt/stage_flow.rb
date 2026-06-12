require "securerandom"

module Crowdbylt
  class StageFlow
    Stage = Struct.new(:status, :label, :action_label, :action_kind, :spinner, keyword_init: true)

    STAGES = [
      Stage.new(status: "submitted", label: "Submitted", action_label: "Submitted", action_kind: "none", spinner: false),
      Stage.new(status: "received", label: "Received", action_label: "Received", action_kind: "none", spinner: true),
      Stage.new(status: "planning", label: "Planning", action_label: "Planning", action_kind: "none", spinner: true),
      Stage.new(status: "reviewing_plan", label: "Reviewing Plan", action_label: "Reviewing Plan", action_kind: "none", spinner: true),
      Stage.new(status: "building", label: "Building", action_label: "Building", action_kind: "none", spinner: true),
      Stage.new(status: "bylding", label: "Building", action_label: "Building", action_kind: "none", spinner: true),
      Stage.new(status: "reviewing_changes", label: "Reviewing Changes", action_label: "Reviewing Changes", action_kind: "none", spinner: true),
      Stage.new(status: "awaiting_acceptance", label: "Awaiting Acceptance", action_label: "Awaiting Acceptance", action_kind: "none", spinner: false),
      Stage.new(status: "merge_checking", label: "Merge Checking", action_label: "Merge Checking", action_kind: "none", spinner: true),
      Stage.new(status: "conflict_resolution", label: "Conflict Resolution", action_label: "Conflict Resolution", action_kind: "none", spinner: true),
      Stage.new(status: "release_review", label: "Release Review", action_label: "Release Review", action_kind: "none", spinner: true),
      Stage.new(status: "release_candidate", label: "Release Candidate", action_label: "Release Candidate", action_kind: "none", spinner: false),
      Stage.new(status: "reviewing", label: "Reviewing", action_label: "Reviewing", action_kind: "none", spinner: false),
      Stage.new(status: "voting", label: "Voting", action_label: "Votes +", action_kind: "vote", spinner: false),
      Stage.new(status: "staging", label: "Staging", action_label: "Staging", action_kind: "none", spinner: false),
      Stage.new(status: "accepted", label: "Accepted", action_label: "Accepted", action_kind: "none", spinner: false),
      Stage.new(status: "deploying", label: "Deploying", action_label: "Deploying", action_kind: "none", spinner: true),
      Stage.new(status: "completed", label: "Completed", action_label: "Play", action_kind: "play", spinner: false),
      Stage.new(status: "shipped", label: "Shipped", action_label: "Play", action_kind: "play", spinner: false)
    ].freeze
    FAILED_STAGE = Stage.new(status: "failed", label: "Failed", action_label: "Failed", action_kind: "none", spinner: false)
    NEEDS_REFINEMENT_STAGE = Stage.new(
      status: "needs_refinement",
      label: "Needs Refinement",
      action_label: "Needs feedback",
      action_kind: "none",
      spinner: false
    )
    DELETED_STAGE = Stage.new(status: "deleted", label: "Deleted", action_label: "Deleted", action_kind: "none", spinner: false)

    VOTES_TO_ADVANCE = 10

    def self.move_card(id, direction)
      new.move_card(id, direction)
    end

    def self.stage_for(card)
      status = BuildCard.normalize_status(card.status)
      return FAILED_STAGE if status == "failed"
      return NEEDS_REFINEMENT_STAGE if status == "needs_refinement"
      return DELETED_STAGE if status == "deleted"

      STAGES.find { |stage| stage.status == status } || STAGES.first
    end

    def self.vote_count(card)
      card.pre_build_votes.count
    end

    def self.stage_index(status)
      normalized_status = BuildCard.normalize_status(status)
      STAGES.index { |stage| stage.status == normalized_status } || 0
    end

    def move_card(id, direction)
      card = BuildCard.find(id)
      normalized_direction = Integer(Array(direction).first)

      next_index =
        if normalized_direction.zero?
          0
        else
          current_index = self.class.stage_index(card.status)
          (current_index + normalized_direction).clamp(0, STAGES.length - 1)
        end

      card.update!(status: STAGES[next_index].status)
      card
    end

    def perform_action(id, action)
      card = BuildCard.find(id)

      case action.to_s
      when "vote"
        add_vote(card)
      when "play"
        card
      else
        raise ArgumentError, "Unknown CrowdBylt stage action: #{action}"
      end
    end

    private

    def add_vote(card)
      card.pre_build_votes.create!(user_gid: "placeholder-vote/#{SecureRandom.uuid}")
      card.reload
    end
  end
end
