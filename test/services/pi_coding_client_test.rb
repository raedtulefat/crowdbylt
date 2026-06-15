require "test_helper"
require "net/http"

module Crowdbylt
  module PiCoding
    class ClientTest < ActiveSupport::TestCase
      setup do
        @previous_base_url = Crowdbylt.configuration.pi_coding_base_url
        @previous_host_root = Crowdbylt.configuration.pi_coding_host_workspace_root
        @previous_container_root = Crowdbylt.configuration.pi_coding_container_workspace_root
      end

      teardown do
        Crowdbylt.configuration.pi_coding_base_url = @previous_base_url
        Crowdbylt.configuration.pi_coding_host_workspace_root = @previous_host_root
        Crowdbylt.configuration.pi_coding_container_workspace_root = @previous_container_root
      end

      test "maps host workspace root to bridge container workspace root" do
        Crowdbylt.configuration.pi_coding_base_url = "http://127.0.0.1:8788"
        Crowdbylt.configuration.pi_coding_host_workspace_root = "/Users/example/app"
        Crowdbylt.configuration.pi_coding_container_workspace_root = "/workspace"
        captured_payload = nil
        fake_response = Net::HTTPOK.new("1.1", "200", "OK")
        fake_response.instance_variable_set(:@read, true)
        fake_response.body = { status: "completed", output_text: "ok" }.to_json

        singleton_class = class << Net::HTTP; self; end
        original_start = Net::HTTP.method(:start)
        singleton_class.define_method(:start) do |_host, _port, use_ssl:, open_timeout:, read_timeout:, &block|
          fake_http = Object.new
          fake_http.define_singleton_method(:request) do |request|
            captured_payload = JSON.parse(request.body)
            fake_response
          end
          block.call(fake_http)
        end

        begin
          Client.new.prompt(
            "workspace_root" => "/Users/example/app/storage/crowdbylt/worktrees/card-1",
            "message" => "Build this"
          )
        ensure
          singleton_class.define_method(:start, original_start)
        end

        assert_equal "/workspace/storage/crowdbylt/worktrees/card-1", captured_payload.fetch("workspace_root")
      end
    end
  end
end
