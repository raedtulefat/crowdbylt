require "test_helper"

class ConfigurationTest < ActiveSupport::TestCase
  teardown do
    load Rails.root.join("config/initializers/crowdbylt.rb")
  end

  test "loads host configuration values" do
    assert_equal "Dummy CrowdBylt Host", Crowdbylt.configuration.project_name
    assert_equal "http://www.example.com", Crowdbylt.configuration.project_url
    assert_equal "/crowdbylt", Crowdbylt.configuration.mount_path
    assert_equal "dummy-callback-value", Crowdbylt.configuration.callback_secret
    assert_equal({ "runner" => "dummy" }, Crowdbylt.configuration.builder_prompt_settings)
  end

  test "raises a clear error when current user integration is missing" do
    Crowdbylt.reset_configuration!

    error = assert_raises(Crowdbylt::MissingConfigurationError) do
      Crowdbylt.configuration.current_user_for(Object.new)
    end

    assert_includes error.message, "current-user integration is not configured"
    assert_includes error.message, "config.current_user"
  end

  test "evaluates host admin predicate" do
    user = Struct.new(:admin?).new(true)
    controller = Object.new

    Crowdbylt.reset_configuration!
    Crowdbylt.configure do |config|
      config.current_user { user }
      config.admin { |resolved_user| resolved_user.admin? }
    end

    assert_same user, Crowdbylt.configuration.current_user_for(controller)
    assert Crowdbylt.configuration.admin_for?(controller, user)
  end

  test "uses default category options unless host provides a category source" do
    Crowdbylt.reset_configuration!

    assert_includes Crowdbylt.configuration.category_options_for, "New feature"

    Crowdbylt.configuration.category_options { ["Game mechanics", "Enemies"] }

    assert_equal ["Game mechanics", "Enemies"], Crowdbylt.configuration.category_options_for
  end
end
