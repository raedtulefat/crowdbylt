require "test_helper"

class AdminFlowTest < ActionDispatch::IntegrationTest
  User = Struct.new(:id, :admin)

  setup do
    Thread.current[:crowdbylt_test_user] = nil
    Crowdbylt.configure do |config|
      config.current_user { Thread.current[:crowdbylt_test_user] }
      config.admin { |user| user&.admin }
      config.pi_command_decision_submitter = nil
      config.pi_command_refinement_submitter = nil
    end
  end

  teardown do
    Thread.current[:crowdbylt_test_user] = nil
    load Rails.root.join("config/initializers/crowdbylt.rb")
  end

  test "non admin cannot access management pages" do
    Thread.current[:crowdbylt_test_user] = User.new(1, false)

    get "/crowdbylt/admin/cards"

    assert_redirected_to "/crowdbylt/"
  end

  test "admin can inspect cards votes and build state" do
    Thread.current[:crowdbylt_test_user] = User.new(1, true)
    card = build_card(status: "reviewing")
    card.pre_build_votes.create!(user_gid: "gid://host/User/2")
    run = card.build_runs.create!(status: "under_review", staging_url: "https://preview.example.test")
    run.result_votes.create!(user_gid: "gid://host/User/2", vote: "accept")

    get "/crowdbylt/admin/cards/#{card.id}"

    assert_response :success
    assert_includes response.body, card.title
    assert_includes response.body, "Reviewing"
    assert_includes response.body, "https://preview.example.test"
    assert_includes response.body, "Vote summary"
    assert_includes response.body, ">1<"
  end

  test "admin board renders staging preview links before final transition" do
    Thread.current[:crowdbylt_test_user] = User.new(1, true)
    card = build_card(status: "reviewing")
    card.build_runs.create!(
      status: "under_review",
      staging_url: "https://preview.example.test/admin"
    )

    get "/crowdbylt/admin/cards"

    assert_response :success
    assert_includes response.body, card.title
    assert_includes response.body, "Open staging preview"
    assert_includes response.body, "https://preview.example.test/admin"
  end

  test "admin board renders kanban lanes and stage actions from engine views" do
    Thread.current[:crowdbylt_test_user] = User.new(1, true)
    card = build_card(status: "submitted")
    failed_card = build_card(title: "Broken build", status: "failed")

    get "/crowdbylt/admin/cards"

    assert_response :success
    assert_includes response.body, 'aria-label="CrowdBylt admin lanes"'
    assert_includes response.body, "crowdbylt-lane-submitted"
    assert_includes response.body, "crowdbylt-lane-failed"
    assert_includes response.body, "Reviewing Changes"
    assert_includes response.body, "Failed"
    assert_includes response.body, "CrowdBylt Settings"
    assert_includes response.body, "/crowdbylt/admin/ai-agent-integration"
    assert_includes response.body, card.title
    assert_includes response.body, failed_card.title
    assert_includes response.body, "Byld it"
    assert_includes response.body, "stage_action"
    assert_not_includes response.body, "Mark buildable"
  end

  test "admin failed card detail renders terminal failed state without stage action" do
    Thread.current[:crowdbylt_test_user] = User.new(1, true)
    card = build_card(status: "failed")

    get "/crowdbylt/admin/cards/#{card.id}"

    assert_response :success
    assert_includes response.body, "Failed"
    assert_not_includes response.body, "stage_action"
  end

  test "admin card detail renders build investigation history" do
    Thread.current[:crowdbylt_test_user] = User.new(1, true)
    card = build_card(status: "failed")
    run = card.build_runs.create!(
      status: "failed",
      failure_message: "Pi RPC prompt timed out waiting for agent_end after 600000ms.",
      pi_command_ticket_id: "pi-ticket-1",
      pi_command_project_id: "demo-project",
      prompt_text: "Build the Flutter web asset fix."
    )
    run.callback_events.create!(
      state: "building",
      summary: "Started the build.",
      payload: { status: "building", summary: "Started the build." }
    )
    run.callback_events.create!(
      state: "failed",
      summary: "Pi RPC prompt timed out waiting for agent_end after 600000ms.",
      payload: {
        status: "failed",
        failure_message: "Pi RPC prompt timed out waiting for agent_end after 600000ms."
      }
    )

    get "/crowdbylt/admin/cards/#{card.id}"

    assert_response :success
    assert_includes response.body, "Build investigation"
    assert_includes response.body, "PiCommand ticket"
    assert_includes response.body, "pi-ticket-1"
    assert_includes response.body, "demo-project"
    assert_includes response.body, "Pi RPC prompt timed out waiting for agent_end after 600000ms."
    assert_includes response.body, "Prompt sent to builder"
    assert_includes response.body, "Build the Flutter web asset fix."
    assert_includes response.body, "Callback timeline"
    assert_includes response.body, "Started the build."
    assert_includes response.body, "&quot;failure_message&quot;"
  end

  test "admin board renders accept action for staging cards" do
    Thread.current[:crowdbylt_test_user] = User.new(1, true)
    card = build_card(status: "staging")
    card.build_runs.create!(
      status: "staging_ready",
      staging_url: "https://preview.example.test/admin-staged"
    )

    get "/crowdbylt/admin/cards"

    assert_response :success
    assert_includes response.body, card.title
    assert_match(/>\s*Accept\s*</, response.body)
  end

  test "admin can mark submitted card voting before public voting" do
    Thread.current[:crowdbylt_test_user] = User.new(1, true)
    card = build_card(status: "submitted")

    patch "/crowdbylt/admin/cards/#{card.id}/transition", params: { status: "voting" }

    assert_redirected_to "/crowdbylt/admin/cards/#{card.id}"
    assert_equal "voting", card.reload.status
  end

  test "admin can finalize post staging outcome" do
    Thread.current[:crowdbylt_test_user] = User.new(1, true)
    card = build_card(status: "staging")
    card.build_runs.create!(status: "staging_ready")

    patch "/crowdbylt/admin/cards/#{card.id}/transition", params: { status: "accepted" }

    assert_redirected_to "/crowdbylt/admin/cards/#{card.id}"
    assert_equal "accepted", card.reload.status
  end

  test "admin accept submits PiCommand decision before finalizing tracked build" do
    Thread.current[:crowdbylt_test_user] = User.new(1, true)
    submitted = []
    Crowdbylt.configuration.pi_command_decision_submitter = lambda do |build_run, decision, summary|
      submitted << [build_run.pi_command_ticket_id, decision, summary]
      { "status" => "accepted" }
    end
    card = build_card(status: "staging")
    card.build_runs.create!(
      status: "staging_ready",
      pi_command_ticket_id: "pi-ticket-1",
      pi_command_project_id: "demo-app"
    )

    patch "/crowdbylt/admin/cards/#{card.id}/transition", params: { status: "accepted", summary: "Looks good" }

    assert_redirected_to "/crowdbylt/admin/cards/#{card.id}"
    assert_equal "accepted", card.reload.status
    assert_equal [["pi-ticket-1", "accepted", "Looks good"]], submitted
  end

  test "admin failed transition rejects tracked PiCommand ticket before marking failed" do
    Thread.current[:crowdbylt_test_user] = User.new(1, true)
    submitted = []
    Crowdbylt.configuration.pi_command_decision_submitter = lambda do |build_run, decision, summary|
      submitted << [build_run.pi_command_ticket_id, decision, summary]
      { "status" => "rejected" }
    end
    card = build_card(status: "reviewing_changes")
    run = card.build_runs.create!(
      status: "reviewing_changes",
      pi_command_ticket_id: "pi-ticket-reviewing",
      pi_command_project_id: "demo-app"
    )

    patch "/crowdbylt/admin/cards/#{card.id}/transition", params: { status: "failed" }

    assert_redirected_to "/crowdbylt/admin/cards/#{card.id}"
    assert_equal "failed", card.reload.status
    assert_equal "failed", run.reload.status
    assert_equal [["pi-ticket-reviewing", "rejected", "CrowdBylt admin marked the card failed."]], submitted
  end

  test "admin accept is blocked when PiCommand does not finalize the decision" do
    Thread.current[:crowdbylt_test_user] = User.new(1, true)
    Crowdbylt.configuration.pi_command_decision_submitter = lambda do |_build_run, _decision, _summary|
      { "status" => "building" }
    end
    card = build_card(status: "staging")
    card.build_runs.create!(
      status: "staging_ready",
      pi_command_ticket_id: "pi-ticket-1",
      pi_command_project_id: "demo-app"
    )

    patch "/crowdbylt/admin/cards/#{card.id}/transition", params: { status: "accepted" }

    assert_redirected_to "/crowdbylt/admin/cards/#{card.id}"
    assert_equal "staging", card.reload.status
  end

  test "non admin cannot transition card state" do
    Thread.current[:crowdbylt_test_user] = User.new(1, false)
    card = build_card(status: "submitted")

    patch "/crowdbylt/admin/cards/#{card.id}/transition", params: { status: "voting" }

    assert_redirected_to "/crowdbylt/"
    assert_equal "submitted", card.reload.status
  end

  test "admin can submit refinement feedback from needs refinement" do
    Thread.current[:crowdbylt_test_user] = User.new(1, true)
    submitted = []
    Crowdbylt.configuration.pi_command_refinement_submitter = lambda do |build_run, feedback, summary|
      submitted << [build_run.pi_command_ticket_id, feedback, summary]
      { "status" => "building" }
    end
    card = build_card(status: "needs_refinement")
    run = card.build_runs.create!(
      status: "staging_ready",
      pi_command_ticket_id: "pi-ticket-refine",
      pi_command_project_id: "demo-app"
    )

    post "/crowdbylt/admin/cards/#{card.id}/refinement",
         params: { feedback: "Fix the web asset loading.", summary: "Needs asset fix" }

    assert_redirected_to "/crowdbylt/admin/cards/#{card.id}"
    assert_equal "bylding", card.reload.status
    assert_equal "building", run.reload.status
    assert_equal [["pi-ticket-refine", "Fix the web asset loading.", "Needs asset fix"]], submitted
  end

  test "admin can submit refinement feedback from staged card without accepting" do
    Thread.current[:crowdbylt_test_user] = User.new(1, true)
    submitted = []
    Crowdbylt.configuration.pi_command_refinement_submitter = lambda do |build_run, feedback, summary|
      submitted << [build_run.pi_command_ticket_id, feedback, summary]
      { "status" => "building" }
    end
    card = build_card(status: "staging")
    card.build_runs.create!(
      status: "staging_ready",
      pi_command_ticket_id: "pi-ticket-staged-refine",
      pi_command_project_id: "demo-app"
    )

    post "/crowdbylt/admin/cards/#{card.id}/refinement",
         params: { feedback: "The preview still hangs." }

    assert_redirected_to "/crowdbylt/admin/cards/#{card.id}"
    assert_equal "bylding", card.reload.status
    assert_equal [["pi-ticket-staged-refine", "The preview still hangs.", nil]], submitted
  end

  test "admin refinement requires feedback" do
    Thread.current[:crowdbylt_test_user] = User.new(1, true)
    card = build_card(status: "needs_refinement")
    card.build_runs.create!(
      status: "staging_ready",
      pi_command_ticket_id: "pi-ticket-blank-refine",
      pi_command_project_id: "demo-app"
    )

    post "/crowdbylt/admin/cards/#{card.id}/refinement", params: { feedback: " " }

    assert_redirected_to "/crowdbylt/admin/cards/#{card.id}"
    assert_equal "needs_refinement", card.reload.status
    assert_equal "Feedback is required.", flash[:alert]
  end

  test "admin refinement refresh redirects back to card" do
    Thread.current[:crowdbylt_test_user] = User.new(1, true)
    card = build_card(status: "bylding")

    get "/crowdbylt/admin/cards/#{card.id}/refinement"

    assert_redirected_to "/crowdbylt/admin/cards/#{card.id}"
  end

  test "non admin cannot submit refinement feedback" do
    Thread.current[:crowdbylt_test_user] = User.new(1, false)
    card = build_card(status: "needs_refinement")

    post "/crowdbylt/admin/cards/#{card.id}/refinement", params: { feedback: "Fix it." }

    assert_redirected_to "/crowdbylt/"
  end

  test "admin card detail shows feedback action for staged and needs refinement cards" do
    Thread.current[:crowdbylt_test_user] = User.new(1, true)
    card = build_card(status: "staging")
    card.build_runs.create!(
      status: "staging_ready",
      pi_command_ticket_id: "pi-ticket-feedback-ui",
      pi_command_project_id: "demo-app"
    )

    get "/crowdbylt/admin/cards/#{card.id}"

    assert_response :success
    assert_includes response.body, "Feedback"
    assert_includes response.body, "Send feedback"
    assert_includes response.body, "disabled"

    card.update!(status: "needs_refinement")
    get "/crowdbylt/admin/cards/#{card.id}"

    assert_response :success
    assert_includes response.body, "Needs Refinement"
    assert_includes response.body, "Refinement feedback"
    assert_not_includes response.body, "Byld it"
  end

  private

  def build_card(attributes = {})
    Crowdbylt::BuildCard.create!(
      {
        title: "Add workspace planning",
        description: "Let the community request a focused workspace planning view.",
        submitter_gid: "gid://host/User/1"
      }.merge(attributes)
    )
  end
end
