require "test_helper"

module Crowdbylt
  class AiAgentPingTest < ActionDispatch::IntegrationTest
    setup do
      @previous_client = Crowdbylt.configuration.pi_coding_client
    end

    teardown do
      Crowdbylt.configuration.pi_coding_client = @previous_client
    end

    test "returns online status when the bridge health check passes" do
      Crowdbylt.configuration.pi_coding_client = Class.new do
        def self.health
          { "status" => "ok" }
        end
      end

      get "/crowdbylt/ai-agent/ping"

      assert_response :success
      assert_equal "online", response.parsed_body.fetch("status")
      assert_equal "I'm here and ready. How can I help you next?", response.parsed_body.fetch("message")
    end

    test "returns offline status when the bridge health check fails" do
      Crowdbylt.configuration.pi_coding_client = Class.new do
        def self.health
          raise PiCoding::Client::Error, "connection refused"
        end
      end

      get "/crowdbylt/ai-agent/ping"

      assert_response :bad_gateway
      assert_equal "offline", response.parsed_body.fetch("status")
      assert_includes response.parsed_body.fetch("message"), "connection refused"
    end
  end
end
