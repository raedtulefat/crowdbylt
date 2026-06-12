require "uri"

module Crowdbylt
  module Admin
    class IntegrationsController < ApplicationController
      MASKED_SETTING_VALUE = "__crowdbylt_saved_secret__".freeze
      SENSITIVE_SETTING_KEYS = %w[
        CROWDBYLT_CALLBACK_SECRET
        CROWDBYLT_PI_CODING_API_KEY
      ].freeze

      before_action :require_crowdbylt_admin!

      def show
        @browser_url = request.base_url
        @integration_prompt = build_integration_prompt
        @configuration_status = configuration_status
        @settings_form_values = settings_form_values
      end

      def test_connection
        result = test_pi_coding_connection
        redirect_to admin_ai_agent_integration_path, notice: result
      rescue StandardError => error
        redirect_to admin_ai_agent_integration_path, alert: error.message
      end

      def update_environment
        key = params.require(:setting_key)
        value = params.require(:setting_value)
        if masked_setting_value?(key, value)
          redirect_to admin_ai_agent_integration_path(anchor: "crowdbylt-env-settings"), notice: "#{key} is already saved."
          return
        end

        persisted_value = EnvironmentFile.new(environment_file_path).update!(key, value)
        apply_runtime_setting(key, persisted_value)

        redirect_to admin_ai_agent_integration_path(anchor: "crowdbylt-env-settings"), notice: "#{key} was saved. Restart the Rails server before relying on it outside this page."
      rescue StandardError => error
        redirect_to admin_ai_agent_integration_path(anchor: "crowdbylt-env-settings"), alert: error.message
      end

      private

      def configuration_status
        Crowdbylt.configuration.required_host_setting_status
      end

      def environment_file_path
        Crowdbylt.configuration.environment_file_path.presence || EnvironmentFile.default_path
      end

      def apply_runtime_setting(key, value)
        config = Crowdbylt.configuration
        case key
        when "CROWDBYLT_PROJECT_URL"
          config.project_url = value
        when "CROWDBYLT_CALLBACK_SECRET"
          config.callback_secret = value
        when "CROWDBYLT_PI_CODING_BASE_URL"
          config.pi_coding_base_url = value
        when "CROWDBYLT_PI_CODING_API_KEY"
          config.pi_coding_api_key = value
        when "CROWDBYLT_WORKTREE_ROOT"
          config.worktree_root = value
        when "CROWDBYLT_PREVIEW_COMMAND"
          config.preview_command = value
        when "CROWDBYLT_PREVIEW_CONTAINER_IMAGE"
          config.preview_container_image = value
        end
      end

      def settings_form_values
        config = Crowdbylt.configuration
        {
          project_url: config.project_url.presence || request.base_url,
          callback_secret: masked_setting_value(config.callback_secret),
          pi_coding_base_url: config.pi_coding_base_url,
          pi_coding_api_key: masked_setting_value(config.pi_coding_api_key),
          worktree_root: config.resolved_worktree_root,
          preview_command: config.preview_command,
          preview_container_image: config.preview_container_image
        }
      end

      def masked_setting_value(value)
        MASKED_SETTING_VALUE if value.present?
      end

      def masked_setting_value?(key, value)
        SENSITIVE_SETTING_KEYS.include?(key.to_s) && value.to_s == MASKED_SETTING_VALUE
      end

      def test_pi_coding_connection
        require "net/http"
        require "json"
        require "uri"

        config = Crowdbylt.configuration
        base_url = required_pi_coding_configuration(:pi_coding_base_url)

        uri = URI.join(base_url.end_with?("/") ? base_url : "#{base_url}/", "health")
        response = Net::HTTP.start(uri.hostname, uri.port, use_ssl: uri.scheme == "https", open_timeout: 5, read_timeout: 5) do |http|
          request = Net::HTTP::Get.new(uri)
          request["Authorization"] = "Bearer #{config.pi_coding_api_key}" if config.pi_coding_api_key.present?
          http.request(request)
        end

        return "pi-coding service health check passed." if response.is_a?(Net::HTTPSuccess)

        raise "pi-coding service health check returned HTTP #{response.code}."
      end

      def required_pi_coding_configuration(name)
        value = Crowdbylt.configuration.public_send(name).presence
        return value if value

        raise "pi-coding #{name.to_s.delete_prefix("pi_coding_").humanize.downcase} is not configured."
      end

      def build_integration_prompt
        config = Crowdbylt.configuration
        workspace_root = config.resolved_worktree_root

        <<~PROMPT
          CrowdBylt now owns the Kanban workflow for #{config.project_name}.

          pi-coding service:
          #{config.pi_coding_base_url.presence || "Set CROWDBYLT_PI_CODING_BASE_URL"}

          Worktree root:
          #{workspace_root}

          CrowdBylt creates isolated Git worktrees, builds prompts locally, sends them to the pi-coding HTTP wrapper, records agent/build runs, and performs admin-controlled merge review before recording a release candidate.
        PROMPT
      end
    end
  end
end
