require "test_helper"
require "net/http"

class AdminIntegrationPromptTest < ActionDispatch::IntegrationTest
  User = Struct.new(:id, :admin)

  setup do
    Thread.current[:crowdbylt_test_user] = nil
    @env_file = Rails.root.join("tmp", "crowdbylt-test.env")
    FileUtils.rm_f(@env_file)
    Crowdbylt.configure do |config|
      config.project_name = "Demo Project"
      config.project_url = "https://demo.example.test"
      config.mount_path = "/crowdbylt"
      config.callback_secret = "test-callback-value"
      config.pi_command_base_url = nil
      config.pi_command_endpoint_token = nil
      config.pi_command_api_key = nil
      config.environment_file_path = @env_file
      config.current_user { Thread.current[:crowdbylt_test_user] }
      config.admin { |user| user&.admin }
    end
  end

  teardown do
    Thread.current[:crowdbylt_test_user] = nil
    FileUtils.rm_f(@env_file) if @env_file
    load Rails.root.join("config/initializers/crowdbylt.rb")
  end

  test "integration prompt page is admin only" do
    Thread.current[:crowdbylt_test_user] = User.new(1, false)

    get "/crowdbylt/admin/ai-agent-integration"

    assert_redirected_to "/crowdbylt/"
  end

  test "admin page includes complete setup-specific prompt" do
    Thread.current[:crowdbylt_test_user] = User.new(1, true)

    get "/crowdbylt/admin/ai-agent-integration"

    assert_response :success
    assert_includes response.body, "CrowdBylt Settings"
    assert_includes response.body, "Connect to PiCommand"
    assert_includes response.body, "Test PiCommand Connection"
    assert_includes response.body, "Generate Secret"
    assert_includes response.body, "Copy"
    assert_includes response.body, "Saved. Copy it before leaving this page."
    assert_includes response.body, "Use Local Default"
    assert_includes response.body, "Copy this URL into PiCommand"
    assert_includes response.body, "PiCommand-reachable CrowdBylt URL"
    assert_includes response.body, "PiCommand sender URL"
    assert_includes response.body, "Save PiCommand URL"
    assert_includes response.body, "Save Endpoint Token"
    assert_includes response.body, "Save API Key"
    assert_includes response.body, "crowdbylt-settings-panel"
    assert_includes response.body, "crowdbylt-settings-grid"
    assert_includes response.body, "crowdbylt-env-setting"
    assert_includes response.body, "crowdbylt-copy-value"
    assert_not_includes response.body, "Save CrowdBylt URL"
    assert_not_includes response.body, "Save Endpoint Path"
    assert_not_includes response.body, "PiCommand endpoint path"
    assert_not_includes response.body, "Use Token Above"
    assert_not_includes response.body, "CROWDBYLT_PI_COMMAND_PROJECT_ID"
    assert_not_includes response.body, "CROWDBYLT_PI_COMMAND_ENDPOINT_PATH"
    assert_includes response.body, "crowdbylt-settings-scroll-y"
    assert_includes response.body, "Demo Project"
    assert_includes response.body, "https://demo.example.test"
    assert_includes response.body, "/crowdbylt"
    assert_includes response.body, "POST https://demo.example.test/crowdbylt/callbacks/build_runs/:build_run_id"
    assert_includes response.body, "X-CrowdBylt-Callback-Secret"
    assert_includes response.body, "under_review"
    assert_includes response.body, "staging_ready"
    assert_includes response.body, "ready for user review"
    assert_includes response.body, "Callback secrets must not be exposed publicly"
    assert_includes response.body, "Open PiCommand and select the generated app"
  end

  test "admin page suggests docker reachable sender URL for loopback project URL" do
    Thread.current[:crowdbylt_test_user] = User.new(1, true)
    Crowdbylt.configuration.project_url = "http://127.0.0.1:3099"

    get "/crowdbylt/admin/ai-agent-integration"

    assert_response :success
    assert_includes response.body, "http://host.docker.internal:3099"
    assert_includes response.body, "loopback-only"
  end

  test "admin board links to integration prompt" do
    Thread.current[:crowdbylt_test_user] = User.new(1, true)

    get "/crowdbylt/admin/cards"

    assert_response :success
    assert_includes response.body, "CrowdBylt Settings"
    assert_includes response.body, "/crowdbylt/admin/ai-agent-integration"
  end

  test "connection test reports missing PiCommand configuration" do
    Thread.current[:crowdbylt_test_user] = User.new(1, true)

    post "/crowdbylt/admin/ai-agent-integration/test-connection"

    assert_redirected_to "/crowdbylt/admin/ai-agent-integration"
    follow_redirect!
    assert_includes response.body, "PiCommand base url is not configured"
  end

  test "connection test probes configured PiCommand ticket intake endpoint" do
    Thread.current[:crowdbylt_test_user] = User.new(1, true)
    Crowdbylt.configuration.pi_command_base_url = "http://127.0.0.1:8787"
    Crowdbylt.configuration.pi_command_endpoint_token = "cbe_test"
    Crowdbylt.configuration.pi_command_api_key = "cbk_test"
    captured_request = nil
    fake_response = Net::HTTPOK.new("1.1", "200", "OK")

    singleton_class = class << Net::HTTP; self; end
    original_start = Net::HTTP.method(:start)
    singleton_class.define_method(:start) do |host, port, use_ssl:, open_timeout:, read_timeout:, &block|
      raise "unexpected host" unless host == "127.0.0.1"
      raise "unexpected port" unless port == 8787
      raise "unexpected ssl" unless use_ssl == false
      raise "unexpected open timeout" unless open_timeout == 5
      raise "unexpected read timeout" unless read_timeout == 5
      fake_http = Object.new
      fake_http.define_singleton_method(:request) do |request|
        captured_request = request
        fake_response
      end
      block.call(fake_http)
    end

    begin
      post "/crowdbylt/admin/ai-agent-integration/test-connection"
    ensure
      singleton_class.define_method(:start, original_start)
    end

    assert_redirected_to "/crowdbylt/admin/ai-agent-integration"
    assert_instance_of Net::HTTP::Post, captured_request
    assert_equal "/api/crowdbylt/integrations/cbe_test/tickets", captured_request.path
    assert_equal "Bearer cbk_test", captured_request["Authorization"]
    assert_equal "true", captured_request["X-CrowdBylt-Connection-Test"]
    assert_includes captured_request.body, "CrowdBylt connection probe"
    follow_redirect!
    assert_includes response.body, "PiCommand ticket intake test passed"
  end

  test "admin can write and replace CrowdBylt environment values" do
    Thread.current[:crowdbylt_test_user] = User.new(1, true)

    post "/crowdbylt/admin/ai-agent-integration/environment",
         params: {
           setting_key: "CROWDBYLT_PI_COMMAND_BASE_URL",
           setting_value: "http://127.0.0.1:8787"
         }

    assert_redirected_to "/crowdbylt/admin/ai-agent-integration#crowdbylt-env-settings"
    assert_equal "http://127.0.0.1:8787", Crowdbylt.configuration.pi_command_base_url
    assert_includes @env_file.read, "CROWDBYLT_PI_COMMAND_BASE_URL=http://127.0.0.1:8787"

    post "/crowdbylt/admin/ai-agent-integration/environment",
         params: {
           setting_key: "CROWDBYLT_PI_COMMAND_BASE_URL",
           setting_value: "http://127.0.0.1:8788"
         }

    contents = @env_file.read
    assert_equal 1, contents.scan("CROWDBYLT_PI_COMMAND_BASE_URL=").length
    assert_includes contents, "CROWDBYLT_PI_COMMAND_BASE_URL=http://127.0.0.1:8788"
  end

  test "admin settings page shows saved values and masks secret fields" do
    Thread.current[:crowdbylt_test_user] = User.new(1, true)
    Crowdbylt.configuration.project_url = "https://saved.example.test"
    Crowdbylt.configuration.callback_secret = "stored-callback-value"
    Crowdbylt.configuration.pi_command_base_url = "https://pi.example.test:8787"
    Crowdbylt.configuration.pi_command_endpoint_token = "/api/crowdbylt/integrations/cbe_saved/tickets"
    Crowdbylt.configuration.pi_command_api_key = "stored-api-key-value"

    get "/crowdbylt/admin/ai-agent-integration"

    assert_response :success
    assert_includes response.body, '<code id="crowdbylt_project_url" class="crowdbylt-copy-value">https://saved.example.test</code>'
    assert_includes response.body, 'value="https://pi.example.test:8787"'
    assert_includes response.body, 'value="cbe_saved"'
    assert_equal 2, response.body.scan('value="__crowdbylt_saved_secret__"').length
    assert_not_includes response.body, "stored-callback-value"
    assert_not_includes response.body, "stored-api-key-value"
  end

  test "admin saving an unchanged masked secret keeps existing value" do
    Thread.current[:crowdbylt_test_user] = User.new(1, true)
    Crowdbylt.configuration.pi_command_api_key = "existing-api-key-value"

    post "/crowdbylt/admin/ai-agent-integration/environment",
         params: {
           setting_key: "CROWDBYLT_PI_COMMAND_API_KEY",
           setting_value: "__crowdbylt_saved_secret__"
         }

    assert_redirected_to "/crowdbylt/admin/ai-agent-integration#crowdbylt-env-settings"
    assert_equal "existing-api-key-value", Crowdbylt.configuration.pi_command_api_key
    refute @env_file.exist?
    follow_redirect!
    assert_includes response.body, "CROWDBYLT_PI_COMMAND_API_KEY is already saved."
  end

  test "admin endpoint token setting normalizes pasted endpoint paths" do
    Thread.current[:crowdbylt_test_user] = User.new(1, true)

    post "/crowdbylt/admin/ai-agent-integration/environment",
         params: {
           setting_key: "CROWDBYLT_PI_COMMAND_ENDPOINT_TOKEN",
           setting_value: "/api/crowdbylt/integrations/cbe_normalized/tickets"
         }

    assert_redirected_to "/crowdbylt/admin/ai-agent-integration#crowdbylt-env-settings"
    assert_equal "cbe_normalized", Crowdbylt.configuration.pi_command_endpoint_token
    assert_includes @env_file.read, "CROWDBYLT_PI_COMMAND_ENDPOINT_TOKEN=cbe_normalized"
  end
end
