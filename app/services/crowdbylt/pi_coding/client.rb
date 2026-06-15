require "json"
require "net/http"
require "uri"

module Crowdbylt
  module PiCoding
    class Client
      class Error < StandardError; end

      def initialize(configuration: Crowdbylt.configuration)
        @configuration = configuration
      end

      def prompt(payload)
        custom_client = configuration.pi_coding_client
        return custom_client.prompt(payload) if custom_client.respond_to?(:prompt)
        return custom_client.call(:prompt, payload) if custom_client.respond_to?(:call)

        request_json(:post, "/prompts", bridge_payload(payload))
      end

      def start_preview(payload)
        custom_client = configuration.pi_coding_client
        return custom_client.start_preview(payload) if custom_client.respond_to?(:start_preview)
        return custom_client.call(:start_preview, payload) if custom_client.respond_to?(:call)

        request_json(:post, "/previews", bridge_payload(payload))
      end

      def health
        custom_client = configuration.pi_coding_client
        return custom_client.health if custom_client.respond_to?(:health)
        return custom_client.call(:health, {}) if custom_client.respond_to?(:call)

        request_json(:get, "/health", nil)
      end

      private

      attr_reader :configuration

      def bridge_payload(payload)
        return payload unless payload.is_a?(Hash)

        mapped = payload.deep_dup
        %w[workspace_root workspaceRoot].each do |key|
          mapped[key] = bridge_workspace_root(mapped[key]) if mapped[key].present?
        end
        mapped
      end

      def bridge_workspace_root(path)
        host_root = configuration.pi_coding_host_workspace_root.to_s.presence
        container_root = configuration.pi_coding_container_workspace_root.to_s.presence
        return path unless host_root && container_root

        expanded_path = File.expand_path(path.to_s)
        expanded_host_root = File.expand_path(host_root)
        return container_root if expanded_path == expanded_host_root
        return path unless expanded_path.start_with?("#{expanded_host_root}/")

        suffix = expanded_path.delete_prefix(expanded_host_root)
        File.join(container_root, suffix.delete_prefix("/"))
      end

      def request_json(method, path, payload)
        base_url = configuration.pi_coding_base_url.to_s.strip
        raise Error, "CrowdBylt pi-coding base URL is not configured." if base_url.blank?

        uri = URI.join(base_url.end_with?("/") ? base_url : "#{base_url}/", path.delete_prefix("/"))
        request = request_for(method, uri)
        request["Accept"] = "application/json"
        request["Authorization"] = "Bearer #{configuration.pi_coding_api_key}" if configuration.pi_coding_api_key.present?
        if payload
          request["Content-Type"] = "application/json"
          request.body = JSON.generate(payload)
        end

        response = Net::HTTP.start(uri.hostname, uri.port, use_ssl: uri.scheme == "https",
                                                   read_timeout: configuration.pi_coding_timeout.to_i,
                                                   open_timeout: 10) do |http|
          http.request(request)
        end

        body = parse_body(response.body)
        return body if response.is_a?(Net::HTTPSuccess)

        raise Error, body["error"].presence || "pi-coding request failed with HTTP #{response.code}."
      rescue Error
        raise
      rescue StandardError => error
        raise Error, "pi-coding request failed: #{error.message}"
      end

      def request_for(method, uri)
        case method
        when :get
          Net::HTTP::Get.new(uri)
        when :post
          Net::HTTP::Post.new(uri)
        else
          raise Error, "Unsupported pi-coding HTTP method: #{method}"
        end
      end

      def parse_body(body)
        JSON.parse(body.presence || "{}")
      rescue JSON::ParserError
        {}
      end
    end
  end
end
