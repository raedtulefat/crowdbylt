module Crowdbylt
  module Admin
    class BuildCardsController < ApplicationController
      before_action :require_crowdbylt_admin!
      before_action :set_build_card, only: %i[show destroy refinement transition queue accept reject fail]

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
        @build_card.status_events.create!(
          from_status: @build_card.status,
          to_status: status,
          event_detail: "CrowdBylt admin moved this card to #{status}.",
          callback_required: false
        )
        @build_card.update!(status: status)
        redirect_to admin_card_path(@build_card), notice: "Card status updated."
      end

      def destroy
        queue_manager.delete(@build_card)
        redirect_to admin_cards_path, notice: "Card deleted."
      rescue Workflow::QueueManager::InvalidTransition => error
        redirect_to admin_card_path(@build_card), alert: error.message
      end

      def queue
        queue_manager.queue(
          @build_card,
          user_gid: crowdbylt_user_gid,
          priority_mode: params[:priority_mode]
        )
        redirect_to admin_card_path(@build_card), notice: "Card queued for pi-coding.", status: :see_other
      rescue Workflow::QueueManager::InvalidTransition => error
        redirect_to admin_card_path(@build_card), alert: error.message, status: :see_other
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

        queue_manager.refine(@build_card, feedback: feedback, summary: params[:summary])
        redirect_to admin_card_path(@build_card), notice: "Refinement feedback queued.", status: :see_other
      rescue Workflow::QueueManager::InvalidTransition => error
        redirect_to admin_card_path(@build_card), alert: error.message, status: :see_other
      end

      def accept
        queue_manager.accept(@build_card, summary: params[:summary])
        redirect_to admin_card_path(@build_card), notice: "Acceptance queued for merge review.", status: :see_other
      rescue Workflow::QueueManager::InvalidTransition => error
        redirect_to admin_card_path(@build_card), alert: error.message, status: :see_other
      end

      def reject
        queue_manager.reject(@build_card, summary: params[:summary])
        redirect_to admin_card_path(@build_card), notice: "Card rejected.", status: :see_other
      rescue Workflow::QueueManager::InvalidTransition => error
        redirect_to admin_card_path(@build_card), alert: error.message, status: :see_other
      end

      def fail
        queue_manager.fail(@build_card, summary: params[:summary])
        redirect_to admin_card_path(@build_card), notice: "Card marked failed.", status: :see_other
      rescue Workflow::QueueManager::InvalidTransition => error
        redirect_to admin_card_path(@build_card), alert: error.message, status: :see_other
      end

      private

      def set_build_card
        @build_card = BuildCard.find(params[:id])
      end

      def latest_build_run
        @build_card.build_runs.order(created_at: :desc).first
      end

      def queue_manager
        @queue_manager ||= Workflow::QueueManager.new
      end
    end
  end
end
