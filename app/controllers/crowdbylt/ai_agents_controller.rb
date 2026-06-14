module Crowdbylt
  class AiAgentsController < ApplicationController
    def ping
      bridge = PiCoding::Client.new.health
      render json: {
        status: "online",
        message: "I'm here and ready. How can I help you next?",
        bridge: bridge
      }
    rescue PiCoding::Client::Error => error
      render json: {
        status: "offline",
        message: "AI agent is offline: #{error.message}"
      }, status: :bad_gateway
    end
  end
end
