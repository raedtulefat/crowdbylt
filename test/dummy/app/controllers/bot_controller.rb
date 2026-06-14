class BotController < ApplicationController
  def ping
    render json: { message: "I'm here and ready. How can I help you next?" }
  end
end
