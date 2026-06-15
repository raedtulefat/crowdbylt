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
      config.pi_coding_base_url = nil
      config.pi_coding_api_key = nil
      config.ai_chat_url = "http://127.0.0.1:7681/"
      config.worktree_root = "/tmp/crowdbylt-worktrees"
      config.preview_command = nil
      config.preview_container_image = nil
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

  test "admin page includes pi-coding setup controls" do
    Thread.current[:crowdbylt_test_user] = User.new(1, true)

    get "/crowdbylt/admin/ai-agent-integration"

    assert_response :success
    assert_includes response.body, "CrowdBylt Settings"
    assert_includes response.body, "Connect to pi-coding"
    assert_includes response.body, "Test pi-coding Connection"
    assert_includes response.body, "CROWDBYLT_PI_CODING_BASE_URL"
    assert_includes response.body, "CROWDBYLT_WORKTREE_ROOT"
    assert_includes response.body, "Use Compose Default"
    assert_includes response.body, "Save pi-coding URL"
    assert_includes response.body, "Save Worktree Root"
    assert_includes response.body, "Preview command"
    assert_includes response.body, "Local workflow contract"
    assert_includes response.body, "Demo Project"
    assert_not_includes response.body, "PiCommand"
    assert_not_includes response.body, "Callback endpoint"
  end

  test "admin board links to settings and chat" do
    Thread.current[:crowdbylt_test_user] = User.new(1, true)

    get "/crowdbylt/admin/cards"

    assert_response :success
    assert_includes response.body, "CrowdBylt Settings"
    assert_includes response.body, "/crowdbylt/admin/ai-agent-integration"
    assert_includes response.body, "Ai Chat"
    assert_includes response.body, "http://127.0.0.1:7681/"
    assert_includes response.body, 'target="_blank"'
    assert_not_includes response.body, "pi-coding Chat"
    assert_not_includes response.body, "/crowdbylt/admin/ai-agent-chat"
  end

  test "internal admin chat page is not mounted" do
    Thread.current[:crowdbylt_test_user] = User.new(1, true)

    get "/crowdbylt/admin/ai-agent-chat"

    assert_response :not_found
  end

  test "connection test reports missing pi-coding configuration" do
    Thread.current[:crowdbylt_test_user] = User.new(1, true)

    post "/crowdbylt/admin/ai-agent-integration/test-connection"

    assert_redirected_to "/crowdbylt/admin/ai-agent-integration"
    follow_redirect!
    assert_includes response.body, "pi-coding base url is not configured"
  end

  test "connection test probes configured pi-coding health endpoint" do
    Thread.current[:crowdbylt_test_user] = User.new(1, true)
    Crowdbylt.configuration.pi_coding_base_url = "http://127.0.0.1:8788"
    Crowdbylt.configuration.pi_coding_api_key = "pct_test"
    captured_request = nil
    fake_response = Net::HTTPOK.new("1.1", "200", "OK")

    singleton_class = class << Net::HTTP; self; end
    original_start = Net::HTTP.method(:start)
    singleton_class.define_method(:start) do |host, port, use_ssl:, open_timeout:, read_timeout:, &block|
      raise "unexpected host" unless host == "127.0.0.1"
      raise "unexpected port" unless port == 8788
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
    assert_instance_of Net::HTTP::Get, captured_request
    assert_equal "/health", captured_request.path
    assert_equal "Bearer pct_test", captured_request["Authorization"]
    follow_redirect!
    assert_includes response.body, "pi-coding service health check passed"
  end

  test "admin can write and replace pi-coding environment values" do
    Thread.current[:crowdbylt_test_user] = User.new(1, true)

    post "/crowdbylt/admin/ai-agent-integration/environment",
         params: {
           setting_key: "CROWDBYLT_PI_CODING_BASE_URL",
           setting_value: "http://pi-coding:8788"
         }

    assert_redirected_to "/crowdbylt/admin/ai-agent-integration#crowdbylt-env-settings"
    assert_equal "http://pi-coding:8788", Crowdbylt.configuration.pi_coding_base_url
    assert_includes @env_file.read, "CROWDBYLT_PI_CODING_BASE_URL=http://pi-coding:8788"

    post "/crowdbylt/admin/ai-agent-integration/environment",
         params: {
           setting_key: "CROWDBYLT_PI_CODING_BASE_URL",
           setting_value: "http://127.0.0.1:8788"
         }

    contents = @env_file.read
    assert_equal 1, contents.scan("CROWDBYLT_PI_CODING_BASE_URL=").length
    assert_includes contents, "CROWDBYLT_PI_CODING_BASE_URL=http://127.0.0.1:8788"
  end

  test "admin settings page shows saved values and masks secret fields" do
    Thread.current[:crowdbylt_test_user] = User.new(1, true)
    Crowdbylt.configuration.project_url = "https://saved.example.test"
    Crowdbylt.configuration.callback_secret = "stored-callback-value"
    Crowdbylt.configuration.pi_coding_base_url = "https://pi.example.test:8788"
    Crowdbylt.configuration.pi_coding_api_key = "stored-api-key-value"

    get "/crowdbylt/admin/ai-agent-integration"

    assert_response :success
    assert_includes response.body, '<code id="crowdbylt_project_url" class="crowdbylt-copy-value">https://saved.example.test</code>'
    assert_includes response.body, 'value="https://pi.example.test:8788"'
    assert_equal 2, response.body.scan('value="__crowdbylt_saved_secret__"').length
    assert_not_includes response.body, "stored-callback-value"
    assert_not_includes response.body, "stored-api-key-value"
  end

  test "admin saving an unchanged masked pi-coding secret keeps existing value" do
    Thread.current[:crowdbylt_test_user] = User.new(1, true)
    Crowdbylt.configuration.pi_coding_api_key = "existing-api-key-value"

    post "/crowdbylt/admin/ai-agent-integration/environment",
         params: {
           setting_key: "CROWDBYLT_PI_CODING_API_KEY",
           setting_value: "__crowdbylt_saved_secret__"
         }

    assert_redirected_to "/crowdbylt/admin/ai-agent-integration#crowdbylt-env-settings"
    assert_equal "existing-api-key-value", Crowdbylt.configuration.pi_coding_api_key
    refute @env_file.exist?
    follow_redirect!
    assert_includes response.body, "CROWDBYLT_PI_CODING_API_KEY is already saved."
  end
end
