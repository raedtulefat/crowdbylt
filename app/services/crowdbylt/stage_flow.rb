require "securerandom"

module Crowdbylt
  class StageFlow
    Stage = Struct.new(:status, :label, :action_label, :action_kind, :spinner, keyword_init: true)

    STAGES = [
      Stage.new(status: "submitted", label: "Submitted", action_label: "Byld it", action_kind: "advance", spinner: false),
      Stage.new(status: "received", label: "Received", action_label: "Received", action_kind: "advance", spinner: true),
      Stage.new(status: "planning", label: "Planning", action_label: "Planning", action_kind: "advance", spinner: true),
      Stage.new(status: "reviewing_plan", label: "Reviewing Plan", action_label: "Reviewing Plan", action_kind: "advance", spinner: true),
      Stage.new(status: "bylding", label: "Bylding", action_label: "Bylding", action_kind: "advance", spinner: true),
      Stage.new(status: "reviewing_changes", label: "Reviewing Changes", action_label: "Reviewing Changes", action_kind: "advance", spinner: true),
      Stage.new(status: "reviewing", label: "Reviewing", action_label: "Ready for votes", action_kind: "advance", spinner: false),
      Stage.new(status: "voting", label: "Voting", action_label: "Votes +", action_kind: "vote", spinner: false),
      Stage.new(status: "staging", label: "Staging", action_label: "Accept", action_kind: "advance", spinner: false),
      Stage.new(status: "accepted", label: "Accepted", action_label: "Ship it", action_kind: "advance", spinner: false),
      Stage.new(status: "deploying", label: "Deploying", action_label: "Deploying", action_kind: "advance", spinner: true),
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
      when "advance"
        if card.status == "submitted"
          start_build(card)
        elsif BuildCard.normalize_status(card.status) == "staging"
          accept_staged_build(card)
        else
          move_card(card.id, 1)
        end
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
      move_card(card.id, 1) if self.class.vote_count(card.reload) >= VOTES_TO_ADVANCE
      card.reload
    end

    def accept_staged_build(card)
      build_run = card.build_runs.order(created_at: :desc).first
      return move_card(card.id, 1) unless tracked_pi_command_build_run?(build_run)

      response = PiCommandDecisionSubmitter.new(
        build_run,
        decision: "accepted",
        summary: "CrowdBylt accepted this staged build."
      ).submit
      response_status = response_value(response, "status").to_s
      unless %w[accepted release_candidate].include?(response_status)
        raise PiCommandDecisionSubmitter::SubmissionError,
              "PiCommand returned #{response_status.presence || "an unfinished state"} for this decision."
      end

      card.update!(status: "accepted")
      card.reload
    end

    def start_build(card)
      existing_run = card.build_runs.order(created_at: :desc).find_by(status: %w[queued building])
      return submit_build_run(existing_run) if existing_run

      build_run = nil
      card.transaction do
        card.update!(status: "deploying")
        build_run = card.build_runs.create!(status: "queued")
      end

      submit_build_run(build_run)
    end

    def submit_build_run(build_run)
      response = PiCommandBuildSubmitter.new(build_run).submit
      response_status = response_status(response)
      next_status = response_status.presence || "building"
      build_run.update!(pi_command_ticket_attributes(response).merge(status: next_status)) if build_run.reload.status == "queued"
      build_run.build_card.update!(status: card_status_for_build_run_status(next_status)) if build_run.build_card.reload.status == "deploying"
      build_run.build_card.reload
    rescue PiCommandBuildSubmitter::ConfigurationError, PiCommandBuildSubmitter::SubmissionError => error
      build_run.update!(status: "failed", failure_message: error.message)
      build_run.build_card.update!(status: "failed")
      build_run.build_card.reload
    end

    def response_status(response)
      status = response_value(response, "status").to_s
      return status if BuildRun::STATUSES.include?(status)

      nil
    end

    def response_value(response, key)
      return unless response.respond_to?(:[])

      response[key.to_s] || response[key.to_sym]
    end

    def pi_command_ticket_attributes(response)
      return {} unless response.respond_to?(:[])

      attributes = {}
      if BuildRun.column_names.include?("pi_command_ticket_id")
        attributes[:pi_command_ticket_id] = response["ticket_id"].presence
      end
      if BuildRun.column_names.include?("pi_command_project_id")
        attributes[:pi_command_project_id] = response["project_id"].presence
      end
      attributes.compact
    end

    def card_status_for_build_run_status(status)
      {
        "queued" => "deploying",
        "building" => "bylding",
        "under_review" => "reviewing",
        "staging_ready" => "staging"
      }.fetch(status, BuildCard.normalize_status(status))
    end

    def tracked_pi_command_build_run?(build_run)
      build_run&.respond_to?(:pi_command_ticket_id) && build_run.pi_command_ticket_id.present?
    end
  end
end
