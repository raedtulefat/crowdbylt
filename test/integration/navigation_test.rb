require "test_helper"

class NavigationTest < ActionDispatch::IntegrationTest
  User = Struct.new(:id, :admin)

  setup do
    Thread.current[:crowdbylt_test_user] = nil
  end

  teardown do
    Thread.current[:crowdbylt_test_user] = nil
    load Rails.root.join("config/initializers/crowdbylt.rb")
  end

  test "engine root renders empty public board page" do
    get "/crowdbylt"

    assert_response :success
    assert_includes response.body, "CrowdBylt"
    assert_includes response.body, 'aria-label="CrowdBylt board lanes"'
    assert_includes response.body, "crowdbylt-lane-submitted"
    assert_includes response.body, "Reviewing Changes"
    assert_includes response.body, "Shipped"
    assert_includes response.body, "No cards"
  end

  test "engine layout links and serves default stylesheet" do
    get "/crowdbylt"

    assert_response :success
    assert_includes response.body, "crowdbylt/application"
    assert_includes response.body, 'name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover"'
    assert_includes response.body, 'data-crowdbylt-theme="light"'
    assert_includes response.body, "crowdbylt-theme"

    get "/assets/crowdbylt/application.css"

    assert_response :success
    assert_includes response.body, "--crowdbylt-primary"
    assert_includes response.body, 'html[data-crowdbylt-theme="dark"]'
    assert_includes response.body, ".crowdbylt-theme-toggle"
    assert_includes response.body, ".crowdbylt-kanban"
    assert_includes response.body, "font-family: var(--crowdbylt-font)"
    assert_not_includes response.body, "@font-face"
    assert_not_includes response.body, "/fonts/"
  end

  test "admin settings menu renders theme toggle between settings links" do
    Thread.current[:crowdbylt_test_user] = User.new(1, true)
    Crowdbylt.configure do |config|
      config.current_user { Thread.current[:crowdbylt_test_user] }
      config.admin { |user| user&.admin }
      configure_required_host_settings(config)
    end

    get "/crowdbylt"

    assert_response :success
    assert_match(/Admin board.*data-crowdbylt-theme-toggle.*CrowdBylt Settings/m, response.body)
    assert_includes response.body, "Dark mode"
    assert_includes response.body, 'aria-pressed="false"'
  end

  test "non admin settings menu hides admin links" do
    Thread.current[:crowdbylt_test_user] = User.new(1, false)
    Crowdbylt.configure do |config|
      config.current_user { Thread.current[:crowdbylt_test_user] }
      config.admin { |user| user&.admin }
    end

    get "/crowdbylt"

    assert_response :success
    assert_includes response.body, "Settings"
    assert_includes response.body, "Dark mode"
    assert_not_includes response.body, "Admin board"
    assert_not_includes response.body, "CrowdBylt Settings"
    assert_not_includes response.body, "/crowdbylt/admin/ai-agent-integration"
  end

  test "admin board redirects to settings when required host settings are missing" do
    Thread.current[:crowdbylt_test_user] = User.new(1, true)
    Crowdbylt.configure do |config|
      config.pi_command_base_url = nil
      config.pi_command_endpoint_token = nil
      config.pi_command_api_key = nil
      config.callback_secret = nil
      config.current_user { Thread.current[:crowdbylt_test_user] }
      config.admin { |user| user&.admin }
    end

    get "/crowdbylt/"

    assert_redirected_to "/crowdbylt/admin/ai-agent-integration"
  end

  test "public board renders cards with counts and links to details" do
    card = Crowdbylt::BuildCard.create!(
      title: "Improve build queue",
      description: "Show the community which request is ready for implementation.",
      category: "Workflow",
      status: "voting",
      submitter_gid: "gid://host/User/1"
    )
    card.pre_build_votes.create!(user_gid: "gid://host/User/2")
    card.build_runs.create!(status: "building")

    get "/crowdbylt"

    assert_response :success
    assert_includes response.body, "crowdbylt-card-labels"
    assert_includes response.body, "crowdbylt-chip-category"
    assert_includes response.body, "Improve build queue"
    assert_includes response.body, "Workflow"
    assert_includes response.body, "Voting"
    assert_includes response.body, "Building"
    assert_includes response.body, "/crowdbylt/cards/#{card.id}"
  end

  test "public board renders staging preview links for cards awaiting user review" do
    card = Crowdbylt::BuildCard.create!(
      title: "Preview build",
      description: "Let visitors test a staged result before voting.",
      category: "Preview",
      status: "reviewing",
      submitter_gid: "gid://host/User/1"
    )
    card.build_runs.create!(
      status: "under_review",
      staging_url: "https://preview.example.test/builds/board"
    )

    get "/crowdbylt"

    assert_response :success
    assert_includes response.body, "Preview build"
    assert_includes response.body, "Open staging preview"
    assert_includes response.body, "https://preview.example.test/builds/board"
  end

  test "public card detail renders build state staging link and result counts" do
    card = Crowdbylt::BuildCard.create!(
      title: "Preview accepted request",
      description: "Let visitors inspect the latest staged result.",
      category: "Preview",
      status: "reviewing",
      submitter_gid: "gid://host/User/1"
    )
    card.pre_build_votes.create!(user_gid: "gid://host/User/2")
    run = card.build_runs.create!(
      status: "under_review",
      staging_url: "https://preview.example.test/builds/1"
    )
    run.result_votes.create!(user_gid: "gid://host/User/2", vote: "accept")

    get "/crowdbylt/cards/#{card.id}"

    assert_response :success
    assert_includes response.body, "Preview accepted request"
    assert_includes response.body, "Let visitors inspect the latest staged result."
    assert_includes response.body, "Reviewing"
    assert_includes response.body, "https://preview.example.test/builds/1"
    assert_includes response.body, "Ready for votes"
    assert_includes response.body, ">1<"
    assert_includes response.body, "Accept"
    assert_not_includes response.body, "Refine"
    assert_not_includes response.body, "Reject"
  end

  test "public board does not render accept action for staging cards" do
    card = Crowdbylt::BuildCard.create!(
      title: "Staged build",
      description: "Let admins accept staged work.",
      category: "Preview",
      status: "staging",
      submitter_gid: "gid://host/User/1"
    )
    card.build_runs.create!(
      status: "staging_ready",
      staging_url: "https://preview.example.test/builds/staged"
    )

    get "/crowdbylt"

    assert_response :success
    assert_includes response.body, "Staged build"
    assert_includes response.body, "Open staging preview"
    assert_not_includes response.body, ">Accept<"
  end

  test "public board does not render byld action for needs refinement cards" do
    Crowdbylt::BuildCard.create!(
      title: "Needs feedback",
      description: "Admins must provide refinement feedback before rebuilding.",
      category: "Preview",
      status: "needs_refinement",
      submitter_gid: "gid://host/User/1"
    )

    get "/crowdbylt"

    assert_response :success
    assert_includes response.body, "Needs feedback"
    assert_includes response.body, "Needs Refinement"
    assert_not_includes response.body, "Byld it"
    assert_not_includes response.body, "stage_action"
  end

  private

  def configure_required_host_settings(config)
    config.pi_command_base_url = "http://127.0.0.1:8787"
    config.pi_command_endpoint_token = "cbe_test"
    config.pi_command_api_key = "cbk_test"
    config.callback_secret = "secret"
  end
end
