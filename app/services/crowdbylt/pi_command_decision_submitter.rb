require "json"
require "net/http"
require "uri"

module Crowdbylt
  class PiCommandDecisionSubmitter
    class ConfigurationError < StandardError; end
    class SubmissionError < StandardError; end

    def initialize(build_run, decision:, summary: nil, configuration: Crowdbylt.configuration)
      @build_run = build_run
      @decision = decision.to_s
      @summary = summary
      @configuration = configuration
    end

    def submit
      custom_submitter = configuration.pi_command_decision_submitter
      return custom_submitter.call(build_run, decision, summary) if custom_submitter.respond_to?(:call)

      validate!
      uri = URI.join(pi_command_base_url, decision_endpoint_path)
      response = Net::HTTP.start(uri.hostname, uri.port, use_ssl: uri.scheme == "https") do |http|
        http.request(build_request(uri))
      end

      return parse_response(response) if response.is_a?(Net::HTTPSuccess)

      raise SubmissionError, "PiCommand rejected the #{decision} decision with HTTP #{response.code}."
    rescue ConfigurationError, SubmissionError
      raise
    rescue StandardError => error
      raise SubmissionError, "PiCommand decision request failed: #{error.message}"
    end

    private

    attr_reader :build_run, :decision, :summary, :configuration

    def validate!
      return if %w[accepted rejected].include?(decision)

      raise SubmissionError, "Unknown PiCommand decision: #{decision}"
    end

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
        decision: decision,
        summary: summary.presence || "CrowdBylt admin marked this build #{decision}."
      }
    end

    def decision_endpoint_path
      ticket_id = build_run.pi_command_ticket_id.to_s.strip
      raise ConfigurationError, "CrowdBylt build run is missing PiCommand ticket id." if ticket_id.blank?

      "/api/crowdbylt/integrations/#{endpoint_token}/tickets/#{ticket_id}/decision"
    end

    def endpoint_token
      token = normalized_endpoint_token(configuration.pi_command_endpoint_token)
      return token if token

      raise ConfigurationError, "CrowdBylt PiCommand endpoint token is not configured."
    end

    def normalized_endpoint_token(value)
      raw_value = value.to_s.strip
      return nil if raw_value.blank?

      raw_value[%r{/integrations/([^/]+)/tickets}, 1] || raw_value
    end

    def pi_command_base_url
      required_configuration(:pi_command_base_url)
    end

    def pi_command_api_key
      required_configuration(:pi_command_api_key)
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
