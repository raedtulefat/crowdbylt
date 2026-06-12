module Crowdbylt
  module Admin
    class ChatsController < ApplicationController
      before_action :require_crowdbylt_admin!

      def show
      end

      def create
        @message = params[:message].to_s.strip
        if @message.blank?
          @error = "Message is required."
          render :show, status: :unprocessable_entity
          return
        end

        response = PiCoding::Client.new.prompt(
          prompt_mode: "DIRECT_CHAT",
          title: "CrowdBylt admin chat",
          message: @message,
          workspace_root: Rails.root.to_s,
          session_id: "crowdbylt-admin-chat"
        )
        @response_text = output_text_from(response)
        render :show
      rescue PiCoding::Client::Error => error
        @error = error.message
        render :show, status: :bad_gateway
      end

      private

      def output_text_from(response)
        response["output_text"].presence ||
          response["outputText"].presence ||
          response["message"].presence ||
          Array(response["logs"]).join("\n").presence ||
          "pi-coding completed without a text response."
      end
    end
  end
end
