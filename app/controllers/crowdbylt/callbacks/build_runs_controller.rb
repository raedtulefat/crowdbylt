module Crowdbylt
  module Callbacks
    class BuildRunsController < ActionController::API
      before_action :authenticate_callback!
      before_action :set_build_run

      STATUS_ALIASES = {
        "queued" => "queued",
        "received" => "received",
        "planning" => "planning",
        "reviewing-plan" => "reviewing_plan",
        "reviewing_plan" => "reviewing_plan",
        "building" => "building",
        "reviewing-changes" => "reviewing_changes",
        "reviewing_changes" => "reviewing_changes",
        "under-review" => "under_review",
        "under_review" => "under_review",
        "staging-ready" => "staging_ready",
        "staging_ready" => "staging_ready",
        "failed" => "failed"
      }.freeze

      def update
        status = normalize_status(params[:status])
        unless status
          render json: { error: "status must be one of queued, received, planning, reviewing_plan, reviewing-plan, building, reviewing_changes, reviewing-changes, under_review, under-review, staging_ready, staging-ready, failed" },
                 status: :unprocessable_content
          return
        end

        @build_run.transaction do
          attributes = {
            status: status,
            staging_url: params[:staging_url].presence || @build_run.staging_url,
            failure_message: params[:failure_message].presence || @build_run.failure_message
          }
          if @build_run.has_attribute?(:pi_command_ticket_id)
            attributes[:pi_command_ticket_id] = params[:pi_ticket_id].presence || @build_run.pi_command_ticket_id
          end
          if @build_run.has_attribute?(:pi_command_project_id)
            attributes[:pi_command_project_id] = params[:project_id].presence || @build_run.pi_command_project_id
          end
          @build_run.update!(attributes)
          @build_run.build_card.update!(status: status)
          @build_run.callback_events.create!(
            state: status,
            payload: callback_payload,
            summary: params[:summary]
          )
        end

        render json: {
          build_run_id: @build_run.id,
          card_id: @build_run.build_card_id,
          status: @build_run.status,
          staging_url: @build_run.staging_url
        }
      end

      private

      def authenticate_callback!
        configured_secret = Crowdbylt.configuration.callback_secret.to_s
        submitted_secret = request.headers["X-CrowdBylt-Callback-Secret"].to_s

        if configured_secret.blank? || !ActiveSupport::SecurityUtils.secure_compare(submitted_secret, configured_secret)
          render json: { error: "invalid callback secret" }, status: :unauthorized
        end
      end

      def set_build_run
        @build_run = BuildRun.find(params[:id])
      end

      def normalize_status(status)
        STATUS_ALIASES[status.to_s]
      end

      def callback_payload
        params.permit(:status, :staging_url, :failure_message, :summary, data: {}).to_h
      end
    end
  end
end
