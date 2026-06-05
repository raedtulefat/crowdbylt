require "uri"

module Crowdbylt
  module Admin
    class IntegrationsController < ApplicationController
      MASKED_SETTING_VALUE = "__crowdbylt_saved_secret__".freeze
      SENSITIVE_SETTING_KEYS = %w[
        CROWDBYLT_CALLBACK_SECRET
        CROWDBYLT_PI_COMMAND_API_KEY
      ].freeze

      before_action :require_crowdbylt_admin!

      def show
        @browser_url = request.base_url
        @pi_command_sender_url = pi_command_sender_url
        @pi_command_sender_note = pi_command_sender_note
        @integration_prompt = build_integration_prompt
        @configuration_status = configuration_status
        @settings_form_values = settings_form_values
      end

      def test_connection
        result = test_pi_command_connection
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

        value = normalized_endpoint_token(value) if key == "CROWDBYLT_PI_COMMAND_ENDPOINT_TOKEN"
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
        when "CROWDBYLT_PI_COMMAND_BASE_URL"
          config.pi_command_base_url = value
        when "CROWDBYLT_PI_COMMAND_ENDPOINT_TOKEN"
          config.pi_command_endpoint_token = value
        when "CROWDBYLT_PI_COMMAND_API_KEY"
          config.pi_command_api_key = value
        end
      end

      def settings_form_values
        config = Crowdbylt.configuration
        {
          project_url: config.project_url.presence || @pi_command_sender_url,
          callback_secret: masked_setting_value(config.callback_secret),
          pi_command_base_url: config.pi_command_base_url,
          pi_command_endpoint_token: config.normalized_pi_command_endpoint_token,
          pi_command_api_key: masked_setting_value(config.pi_command_api_key)
        }
      end

      def masked_setting_value(value)
        MASKED_SETTING_VALUE if value.present?
      end

      def masked_setting_value?(key, value)
        SENSITIVE_SETTING_KEYS.include?(key.to_s) && value.to_s == MASKED_SETTING_VALUE
      end

      def test_pi_command_connection
        require "net/http"
        require "json"
        require "uri"

        config = Crowdbylt.configuration
        base_url = required_pi_command_configuration(:pi_command_base_url)
        api_key = required_pi_command_configuration(:pi_command_api_key)
        endpoint_path = pi_command_endpoint_path

        uri = URI.join(base_url, endpoint_path)
        response = Net::HTTP.start(uri.hostname, uri.port, use_ssl: uri.scheme == "https", open_timeout: 5, read_timeout: 5) do |http|
          http.request(pi_command_probe_request(uri, api_key, config.mount_path.presence || "/crowdbylt"))
        end

        return "PiCommand ticket intake test passed." if response.is_a?(Net::HTTPSuccess)

        raise "PiCommand ticket intake test returned HTTP #{response.code}."
      end

      def pi_command_probe_request(uri, api_key, mount_path)
        request = Net::HTTP::Post.new(uri)
        request["Authorization"] = "Bearer #{api_key}"
        request["Accept"] = "application/json"
        request["Content-Type"] = "application/json"
        request["X-CrowdBylt-Connection-Test"] = "true"
        request.body = JSON.generate(
          title: "CrowdBylt connection probe",
          content: "Validates the configured CrowdBylt ticket intake endpoint without creating a ticket.",
          callback_path: "#{mount_path}/callbacks/build_runs/0"
        )
        request
      end

      def pi_command_endpoint_path
        token = Crowdbylt.configuration.normalized_pi_command_endpoint_token
        return "/api/crowdbylt/integrations/#{token}/tickets" if token

        raise "PiCommand endpoint token is not configured."
      end

      def normalized_endpoint_token(value)
        raw_value = value.to_s.strip
        return nil if raw_value.blank?

        raw_value[%r{/integrations/([^/]+)/tickets}, 1] || raw_value
      end

      def required_pi_command_configuration(name)
        value = Crowdbylt.configuration.public_send(name).presence
        return value if value

        raise "PiCommand #{name.to_s.delete_prefix("pi_command_").humanize.downcase} is not configured."
      end

      def pi_command_sender_url
        configured_url = Crowdbylt.configuration.project_url.presence
        return docker_reachable_url(configured_url) if loopback_url?(configured_url)
        return configured_url if configured_url

        docker_reachable_url(request.base_url)
      end

      def pi_command_sender_note
        if loopback_url?(Crowdbylt.configuration.project_url.presence)
          "The saved CrowdBylt URL is loopback-only. PiCommand runs outside this Rails process, so use the PiCommand-reachable URL below instead."
        elsif loopback_url?(request.base_url)
          "Your browser is using a loopback URL. If PiCommand runs in Docker, it should use the Docker host URL below. In deployed environments, use this app's public HTTPS URL."
        else
          "Use the public URL that PiCommand can reach from where it runs."
        end
      end

      def docker_reachable_url(url)
        uri = URI.parse(url.to_s)
        return url unless loopback_host?(uri.host)

        uri.host = "host.docker.internal"
        uri.to_s
      rescue URI::InvalidURIError
        url
      end

      def loopback_url?(url)
        uri = URI.parse(url.to_s)
        loopback_host?(uri.host)
      rescue URI::InvalidURIError
        false
      end

      def loopback_host?(host)
        host.in?(["127.0.0.1", "localhost", "::1"])
      end

      def build_integration_prompt
        config = Crowdbylt.configuration
        base_url = config.project_url.presence || "HOST_PROJECT_URL"
        mount_path = config.mount_path.presence || "/crowdbylt"
        callback_base = "#{base_url}#{mount_path}/callbacks/build_runs"

        <<~PROMPT
          You are integrating an external AI builder with CrowdBylt for #{config.project_name}.

          Project URL: #{base_url}
          CrowdBylt mount path: #{mount_path}

          When you receive a CrowdBylt build prompt, create an isolated workspace or branch, implement the requested change, run relevant checks, deploy or expose a staging preview when possible, and report progress asynchronously.

          Callback endpoint:
          POST #{callback_base}/:build_run_id

          Authentication:
          Send the shared secret in the X-CrowdBylt-Callback-Secret header. Read the secret from the host environment variable configured for CrowdBylt. Never print, log, commit, or expose the callback secret publicly.

          Expected JSON payload:
          {
            "status": "received | planning | reviewing_plan | reviewing-plan | building | reviewing_changes | reviewing-changes | under_review | under-review | staging_ready | staging-ready | failed",
            "staging_url": "https://preview.example.test/builds/:id",
            "failure_message": "Required when status is failed",
            "summary": "Short human-readable build or failure summary",
            "data": {}
          }

          Status guidance:
          - Send received when PiCommand accepts the job.
          - Send planning, reviewing_plan, building, and reviewing_changes as the structured build cycle advances.
          - Send under_review with a staging_url after the preview is deployed and ready for user review.
          - staging_ready is accepted only for older integrations.
          - Send failed with failure_message and summary when the build cannot be completed.

          Do not modify the host app or command project to use this prompt. The builder should consume the prompt externally and call back to CrowdBylt using the API above.
        PROMPT
      end
    end
  end
end
