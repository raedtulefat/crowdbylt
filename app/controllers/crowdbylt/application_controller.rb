module Crowdbylt
  class ApplicationController < ActionController::Base
    helper Crowdbylt::AiAgentHelper
    helper Crowdbylt::BuildCardsHelper
    helper_method :crowdbylt_current_user, :crowdbylt_admin?, :crowdbylt_signed_in?

    private

    def crowdbylt_current_user
      @crowdbylt_current_user ||= Crowdbylt.configuration.current_user_for(self)
    end

    def crowdbylt_admin?
      Crowdbylt.configuration.admin_for?(self, crowdbylt_current_user)
    end

    def crowdbylt_signed_in?
      crowdbylt_current_user.present?
    end

    def require_crowdbylt_user!
      return if crowdbylt_signed_in?

      redirect_to root_path, alert: "Sign in through the host app to continue."
    end

    def require_crowdbylt_admin!
      return if crowdbylt_admin?

      redirect_to root_path, alert: "Admin access is required."
    end

    def crowdbylt_user_gid(user = crowdbylt_current_user)
      if user.respond_to?(:to_gid_param)
        user.to_gid_param
      elsif user.respond_to?(:to_global_id)
        user.to_global_id.to_s
      elsif user.respond_to?(:id)
        "#{user.class.name}/#{user.id}"
      else
        user.to_s
      end
    end
  end
end
