module Crowdbylt
  class ResultVotesController < ApplicationController
    before_action :require_crowdbylt_user!
    before_action :set_build_run

    def create
      unless @build_run.status == "staging_ready" && @build_run.staging_url.present?
        redirect_to card_path(@build_run.build_card), alert: "Result voting opens after a staging preview is ready."
        return
      end

      vote_value = result_vote_params[:vote].to_s
      unless ResultVote::VOTES.include?(vote_value)
        redirect_to card_path(@build_run.build_card), alert: "That result vote option is disabled."
        return
      end

      vote = @build_run.result_votes.find_or_initialize_by(user_gid: crowdbylt_user_gid)
      if vote.persisted?
        redirect_to card_path(@build_run.build_card), notice: "Your result vote is already recorded."
        return
      end

      vote.vote = vote_value
      if vote.save
        redirect_to card_path(@build_run.build_card), notice: "Your result vote was recorded."
      else
        redirect_to card_path(@build_run.build_card), alert: vote.errors.full_messages.to_sentence
      end
    end

    private

    def set_build_run
      @build_run = BuildRun.find(params[:build_run_id])
    end

    def result_vote_params
      params.require(:result_vote).permit(:vote)
    end
  end
end
