require "test_helper"

class CallbacksTest < ActionDispatch::IntegrationTest
  setup do
    Crowdbylt.configuration.callback_secret = "test-callback-value"
  end

  teardown do
    load Rails.root.join("config/initializers/crowdbylt.rb")
  end

  test "valid callback updates build run card state staging url and records event" do
    card = build_card(status: "queued")
    run = card.build_runs.create!(status: "queued")

    post "/crowdbylt/callbacks/build_runs/#{run.id}",
         headers: { "X-CrowdBylt-Callback-Secret" => "test-callback-value" },
         params: {
           status: "staging-ready",
          staging_url: "https://preview.example.test/builds/99",
          pi_ticket_id: "pi-ticket-99",
          project_id: "demo-app",
          summary: "Preview deployed",
          data: { "commit" => "abc123" }
         },
         as: :json

    assert_response :success
    assert_equal "staging_ready", run.reload.status
    assert_equal "staging", card.reload.status
    assert_equal "https://preview.example.test/builds/99", run.staging_url
    assert_equal "pi-ticket-99", run.pi_command_ticket_id
    assert_equal "demo-app", run.pi_command_project_id
    assert_equal 1, run.callback_events.count
    assert_equal "Preview deployed", run.callback_events.last.summary
    assert_equal "abc123", run.callback_events.last.payload.dig("data", "commit")
  end

  test "review callback opens user review with staging url and records event" do
    card = build_card(status: "reviewing_changes")
    run = card.build_runs.create!(status: "reviewing_changes")

    post "/crowdbylt/callbacks/build_runs/#{run.id}",
         headers: { "X-CrowdBylt-Callback-Secret" => "test-callback-value" },
         params: {
           status: "under-review",
           staging_url: "https://preview.example.test/builds/review",
           summary: "Preview ready for review"
         },
         as: :json

    assert_response :success
    assert_equal "under_review", run.reload.status
    assert_equal "reviewing", card.reload.status
    assert_equal "https://preview.example.test/builds/review", run.staging_url
    assert_equal "under_review", run.callback_events.last.state
    assert_equal "Preview ready for review", run.callback_events.last.summary
  end

  test "invalid callback secret is rejected without state changes" do
    card = build_card(status: "queued")
    run = card.build_runs.create!(status: "queued")

    post "/crowdbylt/callbacks/build_runs/#{run.id}",
         headers: { "X-CrowdBylt-Callback-Secret" => "wrong-callback-value" },
         params: { status: "building" },
         as: :json

    assert_response :unauthorized
    assert_equal "queued", run.reload.status
    assert_equal "deploying", card.reload.status
    assert_equal 0, run.callback_events.count
  end

  test "building callback updates build run and card state" do
    card = build_card(status: "queued")
    run = card.build_runs.create!(status: "queued")

    post "/crowdbylt/callbacks/build_runs/#{run.id}",
         headers: { "X-CrowdBylt-Callback-Secret" => "test-callback-value" },
         params: { status: "building", summary: "Builder started implementation" },
         as: :json

    assert_response :success
    assert_equal "building", run.reload.status
    assert_equal "building", card.reload.status
    assert_equal "Builder started implementation", run.callback_events.last.summary
  end

  test "structured planning callback updates build run and card state" do
    card = build_card(status: "deploying")
    run = card.build_runs.create!(status: "queued")

    post "/crowdbylt/callbacks/build_runs/#{run.id}",
         headers: { "X-CrowdBylt-Callback-Secret" => "test-callback-value" },
         params: { status: "reviewing_plan", summary: "Builder is reviewing the plan" },
         as: :json

    assert_response :success
    assert_equal "reviewing_plan", run.reload.status
    assert_equal "reviewing_plan", card.reload.status
    assert_equal "reviewing_plan", run.callback_events.last.state
    assert_equal "Builder is reviewing the plan", run.callback_events.last.summary
  end

  test "malformed status is rejected without state changes" do
    card = build_card(status: "queued")
    run = card.build_runs.create!(status: "queued")

    post "/crowdbylt/callbacks/build_runs/#{run.id}",
         headers: { "X-CrowdBylt-Callback-Secret" => "test-callback-value" },
         params: { status: "accepted" },
         as: :json

    assert_response :unprocessable_content
    assert_equal "queued", run.reload.status
    assert_equal 0, run.callback_events.count
  end

  test "failed callback stores failure details" do
    card = build_card(status: "bylding")
    run = card.build_runs.create!(status: "building")

    post "/crowdbylt/callbacks/build_runs/#{run.id}",
         headers: { "X-CrowdBylt-Callback-Secret" => "test-callback-value" },
         params: { status: "failed", failure_message: "Tests failed", summary: "RSpec failed" },
         as: :json

    assert_response :success
    assert_equal "failed", run.reload.status
    assert_equal "failed", card.reload.status
    assert_equal "Tests failed", run.failure_message
    assert_equal "failed", run.callback_events.last.state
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
