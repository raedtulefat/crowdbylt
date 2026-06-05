module Crowdbylt
  class BuildCardsController < ApplicationController
    before_action :redirect_admin_to_required_settings, only: :index
    before_action :require_crowdbylt_user!, only: %i[new create vote stage_action]
    before_action :set_build_card, only: %i[show vote stage_action]

    def index
      @build_cards = BuildCard.where.not(status: "deleted").order(created_at: :desc)
    end

    def new
      @build_card = BuildCard.new
    end

    def create
      @build_card = BuildCard.new(build_card_params)
      @build_card.status = "submitted"
      @build_card.submitter_gid = crowdbylt_user_gid

      if @build_card.save
        redirect_to card_path(@build_card), notice: "Card submitted."
      else
        render :new, status: :unprocessable_entity
      end
    end

    def show
      @latest_build_run = @build_card.build_runs.order(created_at: :desc).first
    end

    def vote
      if @build_card.status != "voting"
        redirect_to card_path(@build_card), alert: "This card is not ready for voting."
        return
      end

      vote = @build_card.pre_build_votes.find_or_initialize_by(user_gid: crowdbylt_user_gid)
      if vote.persisted?
        redirect_to card_path(@build_card), notice: "Your vote is already recorded."
        return
      end

      vote.save!
      queue_first_build_run!
      redirect_to card_path(@build_card), notice: "Your vote was recorded."
    end

    def stage_action
      StageFlow.new.perform_action(@build_card.id, params[:stage_action])
      redirect_back fallback_location: card_path(@build_card), notice: "Card status updated."
    rescue PiCommandDecisionSubmitter::ConfigurationError, PiCommandDecisionSubmitter::SubmissionError => error
      redirect_back fallback_location: card_path(@build_card), alert: error.message
    end

    private

    def redirect_admin_to_required_settings
      return unless crowdbylt_admin?
      return if Crowdbylt.configuration.required_host_settings_configured?

      redirect_to admin_ai_agent_integration_path, alert: "Complete the required CrowdBylt settings before using the board."
    end

    def set_build_card
      @build_card = BuildCard.find(params[:id])
    end

    def build_card_params
      params.require(:build_card).permit(:title, :description, :category)
    end

    def queue_first_build_run!
      return if @build_card.build_runs.exists?

      @build_card.transaction do
        @build_card.update!(status: "deploying")
        @build_card.build_runs.create!(status: "queued")
      end
    end
  end
end
