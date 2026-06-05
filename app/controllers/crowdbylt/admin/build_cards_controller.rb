module Crowdbylt
  module Admin
    class BuildCardsController < ApplicationController
      before_action :require_crowdbylt_admin!
      before_action :set_build_card, only: %i[show destroy refinement transition]

      TRANSITIONS = {
        "voting" => "voting",
        "accepted" => "accepted",
        "rejected" => "rejected",
        "failed" => "failed"
      }.freeze

      def index
        @build_cards = BuildCard.where.not(status: "deleted").order(created_at: :desc)
      end

      def show
        @latest_build_run = @build_card.build_runs.order(created_at: :desc).first
        @build_runs = @build_card.build_runs.includes(:callback_events).order(created_at: :asc)
      end

      def transition
        status = TRANSITIONS.fetch(params[:status]) do
          redirect_to admin_card_path(@build_card), alert: "Unknown CrowdBylt status."
          return
        end
        decision_response = submit_pi_command_decision(status)
        return if performed?

        @build_card.update!(status: status)
        redirect_to admin_card_path(@build_card), notice: decision_response.presence || "Card status updated."
      end

      def destroy
        build_run = latest_build_run
        PiCommandTicketDeleteSubmitter.new(build_run).submit if tracked_pi_command_build_run?(build_run)
        @build_card.update!(status: "deleted")
        redirect_to admin_cards_path, notice: "Card deleted."
      rescue PiCommandTicketDeleteSubmitter::ConfigurationError, PiCommandTicketDeleteSubmitter::SubmissionError => error
        redirect_to admin_card_path(@build_card), alert: error.message
      end

      def refinement
        unless request.post?
          redirect_to admin_card_path(@build_card), status: :see_other
          return
        end

        feedback = params[:feedback].to_s.strip
        if feedback.blank?
          redirect_to admin_card_path(@build_card), alert: "Feedback is required.", status: :see_other
          return
        end

        build_run = latest_build_run
        unless tracked_pi_command_build_run?(build_run)
          redirect_to admin_card_path(@build_card), alert: "This card does not have a tracked PiCommand ticket to refine.", status: :see_other
          return
        end

        response = PiCommandRefinementSubmitter.new(build_run, feedback: feedback, summary: params[:summary]).submit
        response_status = response.respond_to?(:[]) ? response["status"].to_s : ""
        next_status = BuildRun::STATUSES.include?(response_status) ? response_status : "building"
        build_run.update!(status: next_status)
        @build_card.update!(status: card_status_for_build_run_status(next_status))
        redirect_to admin_card_path(@build_card), notice: "Refinement feedback sent to PiCommand.", status: :see_other
      rescue PiCommandRefinementSubmitter::ConfigurationError, PiCommandRefinementSubmitter::SubmissionError => error
        redirect_to admin_card_path(@build_card), alert: error.message, status: :see_other
      end

      private

      def set_build_card
        @build_card = BuildCard.find(params[:id])
      end

      def latest_build_run
        @build_card.build_runs.order(created_at: :desc).first
      end

      def tracked_pi_command_build_run?(build_run)
        build_run&.has_attribute?(:pi_command_ticket_id) && build_run.pi_command_ticket_id.present?
      end

      def submit_pi_command_decision(status)
        return unless %w[accepted rejected failed].include?(status)

        build_run = latest_build_run
        return unless tracked_pi_command_build_run?(build_run)

        decision = status == "failed" ? "rejected" : status
        summary = params[:summary].presence || ("CrowdBylt admin marked the card failed." if status == "failed")
        response = PiCommandDecisionSubmitter.new(build_run, decision: decision, summary: summary).submit
        response_status = response.respond_to?(:[]) ? response["status"].to_s : ""
        expected_statuses = status == "accepted" ? %w[accepted release_candidate] : ["rejected"]
        unless expected_statuses.include?(response_status)
          redirect_to admin_card_path(@build_card), alert: "PiCommand returned #{response_status.presence || "an unfinished state"} for this decision."
          return
        end

        build_run.update!(status: "failed") if status == "failed"
        "PiCommand #{status == "accepted" ? "merged the branch and marked a release candidate" : "rejected the branch"}."
      rescue PiCommandDecisionSubmitter::ConfigurationError, PiCommandDecisionSubmitter::SubmissionError => error
        redirect_to admin_card_path(@build_card), alert: error.message
      end

      def card_status_for_build_run_status(status)
        {
          "queued" => "deploying",
          "received" => "received",
          "planning" => "planning",
          "reviewing_plan" => "reviewing_plan",
          "building" => "bylding",
          "reviewing_changes" => "reviewing_changes",
          "under_review" => "reviewing",
          "staging_ready" => "staging",
          "failed" => "failed"
        }.fetch(status, "bylding")
      end
    end
  end
end
