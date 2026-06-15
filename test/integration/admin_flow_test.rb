require "test_helper"

class AdminFlowTest < ActionDispatch::IntegrationTest
  User = Struct.new(:id, :admin)

  setup do
    Thread.current[:crowdbylt_test_user] = nil
    Crowdbylt.configure do |config|
      config.current_user { Thread.current[:crowdbylt_test_user] }
      config.admin { |user| user&.admin }
      config.pi_coding_base_url = "http://pi-coding:8788"
      config.ai_chat_url = "http://127.0.0.1:7681/"
      config.worktree_root = "/tmp/crowdbylt-worktrees"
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

  test "admin board renders kanban lanes and local workflow actions" do
    Thread.current[:crowdbylt_test_user] = User.new(1, true)
    card = build_card(status: "submitted")
    failed_card = build_card(title: "Broken build", status: "failed")

    get "/crowdbylt/admin/cards"

    assert_response :success
    assert_includes response.body, 'aria-label="CrowdBylt admin lanes"'
    assert_includes response.body, "crowdbylt-lane-submitted"
    assert_includes response.body, "crowdbylt-lane-failed"
    assert_includes response.body, "Reviewing Changes"
    assert_includes response.body, "Awaiting Acceptance"
    assert_includes response.body, "CrowdBylt Settings"
    assert_includes response.body, "Ai Chat"
    assert_includes response.body, "http://127.0.0.1:7681/"
    assert_not_includes response.body, "/crowdbylt/admin/ai-agent-chat"
    assert_includes response.body, card.title
    assert_includes response.body, failed_card.title
    assert_includes response.body, "Queue"
    assert_not_includes response.body, "stage_action"
    assert_not_includes response.body, "Byld it"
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

  test "admin card detail renders build investigation and local timeline" do
    Thread.current[:crowdbylt_test_user] = User.new(1, true)
    card = build_card(status: "failed")
    run = card.build_runs.create!(
      status: "failed",
      prompt_mode: "BUILD",
      builder_status: "failed",
      failure_message: "Pi RPC prompt timed out waiting for agent_end after 600000ms.",
      prompt_text: "Build the web asset fix."
    )
    card.status_events.create!(
      build_run: run,
      from_status: "building",
      to_status: "failed",
      event_detail: "Pi RPC prompt timed out waiting for agent_end after 600000ms."
    )

    get "/crowdbylt/admin/cards/#{card.id}"

    assert_response :success
    assert_includes response.body, "Build investigation"
    assert_includes response.body, "Prompt mode"
    assert_includes response.body, "BUILD"
    assert_includes response.body, "Pi RPC prompt timed out waiting for agent_end after 600000ms."
    assert_includes response.body, "Prompt sent to builder"
    assert_includes response.body, "Build the web asset fix."
    assert_includes response.body, "Workflow timeline"
  end

  test "admin can mark submitted card voting before public voting" do
    Thread.current[:crowdbylt_test_user] = User.new(1, true)
    card = build_card(status: "submitted")

    patch "/crowdbylt/admin/cards/#{card.id}/transition", params: { status: "voting" }

    assert_redirected_to "/crowdbylt/admin/cards/#{card.id}"
    assert_equal "voting", card.reload.status
  end

  test "admin queue moves submitted card to received" do
    Thread.current[:crowdbylt_test_user] = User.new(1, true)
    card = build_card(status: "submitted")

    post "/crowdbylt/admin/cards/#{card.id}/queue"

    assert_redirected_to "/crowdbylt/admin/cards/#{card.id}"
    assert_equal "received", card.reload.status
    assert_equal "AdminFlowTest::User/1", card.queued_by_gid
    assert_equal "Queued for pi-coding.", card.last_agent_run_summary
  end

  test "admin accept records local decision and queues merge checking" do
    Thread.current[:crowdbylt_test_user] = User.new(1, true)
    card = build_card(status: "awaiting_acceptance")

    post "/crowdbylt/admin/cards/#{card.id}/accept", params: { summary: "Looks good" }

    assert_redirected_to "/crowdbylt/admin/cards/#{card.id}"
    assert_equal "merge_checking", card.reload.status
    assert_equal "accepted", card.admin_decision
    assert_equal "Looks good", card.admin_decision_summary
  end

  test "admin reject records local decision" do
    Thread.current[:crowdbylt_test_user] = User.new(1, true)
    card = build_card(status: "awaiting_acceptance")

    post "/crowdbylt/admin/cards/#{card.id}/reject", params: { summary: "Not ready" }

    assert_redirected_to "/crowdbylt/admin/cards/#{card.id}"
    assert_equal "rejected", card.reload.status
    assert_equal "rejected", card.admin_decision
    assert_equal "Not ready", card.admin_decision_summary
  end

  test "admin fail marks workflow failed" do
    Thread.current[:crowdbylt_test_user] = User.new(1, true)
    card = build_card(status: "reviewing_changes")

    post "/crowdbylt/admin/cards/#{card.id}/fail", params: { summary: "Stop this build" }

    assert_redirected_to "/crowdbylt/admin/cards/#{card.id}"
    assert_equal "failed", card.reload.status
    assert_equal "Stop this build", card.last_agent_run_summary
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
    card = build_card(status: "needs_refinement")

    post "/crowdbylt/admin/cards/#{card.id}/refinement",
         params: { feedback: "Fix the web asset loading.", summary: "Needs asset fix" }

    assert_redirected_to "/crowdbylt/admin/cards/#{card.id}"
    assert_equal "building", card.reload.status
    assert_equal "Fix the web asset loading.", card.build_feedback
    assert_equal "Needs asset fix", card.last_agent_run_summary
  end

  test "admin refinement requires feedback" do
    Thread.current[:crowdbylt_test_user] = User.new(1, true)
    card = build_card(status: "needs_refinement")

    post "/crowdbylt/admin/cards/#{card.id}/refinement", params: { feedback: " " }

    assert_redirected_to "/crowdbylt/admin/cards/#{card.id}"
    assert_equal "needs_refinement", card.reload.status
    assert_equal "Feedback is required.", flash[:alert]
  end

  test "admin refinement refresh redirects back to card" do
    Thread.current[:crowdbylt_test_user] = User.new(1, true)
    card = build_card(status: "building")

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

    get "/crowdbylt/admin/cards/#{card.id}"

    assert_response :success
    assert_includes response.body, "Feedback"
    assert_includes response.body, "Send feedback"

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
