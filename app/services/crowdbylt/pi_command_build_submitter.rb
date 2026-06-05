require "json"
require "net/http"
require "uri"

module Crowdbylt
  class PiCommandBuildSubmitter
    class ConfigurationError < StandardError; end
    class SubmissionError < StandardError; end

    def initialize(build_run, configuration: Crowdbylt.configuration)
      @build_run = build_run
      @build_card = build_run.build_card
      @configuration = configuration
    end

    def submit
      custom_submitter = configuration.pi_command_submitter
      return custom_submitter.call(build_run) if custom_submitter.respond_to?(:call)

      uri = URI.join(pi_command_base_url, pi_command_endpoint_path)
      response = Net::HTTP.start(uri.hostname, uri.port, use_ssl: uri.scheme == "https") do |http|
        http.request(build_request(uri))
      end

      return parse_response(response) if response.is_a?(Net::HTTPSuccess)

      raise SubmissionError, "PiCommand rejected the build request with HTTP #{response.code}."
    rescue ConfigurationError, SubmissionError
      raise
    rescue StandardError => error
      raise SubmissionError, "PiCommand build request failed: #{error.message}"
    end

    private

    attr_reader :build_run, :build_card, :configuration

    def build_request(uri)
      request = Net::HTTP::Post.new(uri)
      request["Authorization"] = "Bearer #{pi_command_api_key}"
      request["Accept"] = "application/json"
      request["Content-Type"] = "application/json"
      request.body = JSON.generate(payload)
      request
    end

    def payload
      {
        title: build_card.title,
        content: content,
        external_ticket_id: build_run.id.to_s,
        callback_path: callback_path,
        idempotency_key: "crowdbylt-build-run-#{build_run.id}",
        priority: "queued"
      }
    end

    def content
      [
        build_run.prompt_text.presence || build_run.render_prompt_text,
        "",
        "Original card description:",
        build_card.description
      ].join("\n")
    end

    def callback_path
      "#{mount_path}/callbacks/build_runs/#{build_run.id}"
    end

    def mount_path
      configuration.mount_path.presence || "/crowdbylt"
    end

    def pi_command_base_url
      required_configuration(:pi_command_base_url)
    end

    def pi_command_api_key
      required_configuration(:pi_command_api_key)
    end

    def pi_command_endpoint_path
      token = normalized_endpoint_token(configuration.pi_command_endpoint_token)
      return "/api/crowdbylt/integrations/#{token}/tickets" if token

      raise ConfigurationError, "CrowdBylt PiCommand endpoint token is not configured."
    end

    def normalized_endpoint_token(value)
      raw_value = value.to_s.strip
      return nil if raw_value.blank?

      raw_value[%r{/integrations/([^/]+)/tickets}, 1] || raw_value
    end

    def required_configuration(name)
      value = configuration.public_send(name).presence
      return value if value

      raise ConfigurationError, "CrowdBylt #{name} is not configured."
    end

    def parse_response(response)
      JSON.parse(response.body.presence || "{}")
    rescue JSON::ParserError
      {}
    end
  end
end
