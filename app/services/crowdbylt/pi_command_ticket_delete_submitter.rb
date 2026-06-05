require "json"
require "net/http"
require "uri"

module Crowdbylt
  class PiCommandTicketDeleteSubmitter
    class ConfigurationError < StandardError; end
    class SubmissionError < StandardError; end

    def initialize(build_run, configuration: Crowdbylt.configuration)
      @build_run = build_run
      @configuration = configuration
    end

    def submit
      custom_submitter = configuration.pi_command_ticket_delete_submitter
      return custom_submitter.call(build_run) if custom_submitter.respond_to?(:call)

      uri = URI.join(pi_command_base_url, delete_endpoint_path)
      response = Net::HTTP.start(uri.hostname, uri.port, use_ssl: uri.scheme == "https") do |http|
        http.request(build_request(uri))
      end

      return parse_response(response) if response.is_a?(Net::HTTPSuccess)
      return { "status" => "missing" } if response.code.to_i == 404

      raise SubmissionError, "PiCommand rejected the ticket delete request with HTTP #{response.code}."
    rescue ConfigurationError, SubmissionError
      raise
    rescue StandardError => error
      raise SubmissionError, "PiCommand ticket delete request failed: #{error.message}"
    end

    private

    attr_reader :build_run, :configuration

    def build_request(uri)
      request = Net::HTTP::Delete.new(uri)
      request["Authorization"] = "Bearer #{pi_command_api_key}"
      request["Accept"] = "application/json"
      request
    end

    def delete_endpoint_path
      ticket_id = build_run.pi_command_ticket_id.to_s.strip
      raise ConfigurationError, "CrowdBylt build run is missing PiCommand ticket id." if ticket_id.blank?

      "/api/crowdbylt/integrations/#{endpoint_token}/tickets/#{ticket_id}"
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
