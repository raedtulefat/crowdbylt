require "test_helper"
require "rails/generators/test_case"
require "generators/crowdbylt/install_generator"

class InstallGeneratorTest < Rails::Generators::TestCase
  tests Crowdbylt::Generators::InstallGenerator
  destination Rails.root.join("tmp/generator_destination")
  setup :prepare_destination

  setup do
    FileUtils.mkdir_p(destination_root.join("config"))
    FileUtils.mkdir_p(destination_root.join("db/migrate"))
    File.write(destination_root.join("Gemfile"), %(source "https://rubygems.org"\n))
    File.write(destination_root.join("config/routes.rb"), "Rails.application.routes.draw do\nend\n")
  end

  test "aborts before creating files when current user integration is missing" do
    run_generator

    assert_no_file "config/initializers/crowdbylt.rb"
    assert_file "config/routes.rb", "Rails.application.routes.draw do\nend\n"
  end

  test "installs initializer and mount route when current user check is skipped" do
    run_generator [
      "--skip-current-user-check",
      "--project-name=Demo Project",
      "--project-url=https://demo.example.test",
      "--mount-path=/community",
      "--callback-secret-env=DEMO_CROWDBYLT_CALLBACK_VALUE",
      "--current-user-method=authenticated_user",
      "--admin-predicate=user.respond_to?(:owner?) && user.owner?"
    ]

    assert_file "config/initializers/crowdbylt.rb" do |contents|
      assert_includes contents, 'config.project_name = "Demo Project"'
      assert_includes contents, 'config.project_url = "https://demo.example.test"'
      assert_includes contents, 'config.mount_path = "/community"'
      assert_includes contents, 'ENV["DEMO_CROWDBYLT_CALLBACK_VALUE"]'
      assert_includes contents, 'config.pi_coding_base_url = ENV["CROWDBYLT_PI_CODING_BASE_URL"].presence || nil'
      assert_includes contents, 'config.pi_coding_api_key = ENV["CROWDBYLT_PI_CODING_API_KEY"]'
      assert_includes contents, 'config.ai_chat_url = ENV["CROWDBYLT_AI_CHAT_URL"].presence || "http://127.0.0.1:7681/"'
      assert_includes contents, 'config.pi_coding_host_workspace_root = Rails.root.to_s'
      assert_includes contents, 'config.pi_coding_container_workspace_root = "/workspace"'
      assert_includes contents, 'config.worktree_root = ENV["CROWDBYLT_WORKTREE_ROOT"]'
      assert_not_includes contents, "CROWDBYLT_PI_COMMAND_PROJECT_ID"
      assert_not_includes contents, "CROWDBYLT_PI_COMMAND_ENDPOINT_PATH"
      assert_includes contents, "crowdbylt_environment_file = Crowdbylt::EnvironmentFile.default_path"
      assert_includes contents, "Crowdbylt::EnvironmentFile.load!(crowdbylt_environment_file)"
      assert_includes contents, "config.environment_file_path = crowdbylt_environment_file"
      assert_includes contents, "config.symb_path = nil"
      assert_includes contents, "config.current_user { authenticated_user }"
      assert_includes contents, "user.respond_to?(:owner?) && user.owner?"
      assert_includes contents, "# config.category_options do"
    end

    assert_file "config/routes.rb" do |contents|
      assert_includes contents, 'mount Crowdbylt::Engine => "/community", as: :crowdbylt'
    end

    assert_file "db/migrate/20260524000000_create_crowdbylt_core_tables.rb"
  end
end
