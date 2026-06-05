require "test_helper"

class ResultVotingTest < ActionDispatch::IntegrationTest
  User = Struct.new(:id)

  setup do
    Thread.current[:crowdbylt_test_user] = nil
    Crowdbylt.configure do |config|
      config.current_user { Thread.current[:crowdbylt_test_user] }
      config.admin { false }
    end
  end

  teardown do
    Thread.current[:crowdbylt_test_user] = nil
    load Rails.root.join("config/initializers/crowdbylt.rb")
  end

  test "anonymous users cannot result vote" do
    run = staging_ready_run

    post "/crowdbylt/build_runs/#{run.id}/result_votes", params: { result_vote: { vote: "accept" } }

    assert_redirected_to "/crowdbylt/"
    assert_equal 0, run.result_votes.count
  end

  test "logged in users can accept staging ready result" do
    Thread.current[:crowdbylt_test_user] = User.new(8)
    run = staging_ready_run

    post "/crowdbylt/build_runs/#{run.id}/result_votes", params: { result_vote: { vote: "accept" } }

    assert_redirected_to "/crowdbylt/cards/#{run.build_card.id}"
    assert_equal 1, run.result_votes.count
    assert_equal "accept", run.result_votes.last.vote
    assert_equal "staging", run.build_card.reload.status
  end

  test "refine and reject result votes are disabled" do
    Thread.current[:crowdbylt_test_user] = User.new(8)
    run = staging_ready_run

    %w[refine reject].each do |vote|
      post "/crowdbylt/build_runs/#{run.id}/result_votes", params: { result_vote: { vote: vote } }
    end

    assert_equal 0, run.result_votes.count
  end

  test "duplicate result vote is idempotent" do
    Thread.current[:crowdbylt_test_user] = User.new(8)
    run = staging_ready_run

    2.times do
      post "/crowdbylt/build_runs/#{run.id}/result_votes", params: { result_vote: { vote: "accept" } }
    end

    assert_equal 1, run.result_votes.count
  end

  test "result voting requires staging preview" do
    Thread.current[:crowdbylt_test_user] = User.new(8)
    run = build_card(status: "bylding").build_runs.create!(status: "building")

    post "/crowdbylt/build_runs/#{run.id}/result_votes", params: { result_vote: { vote: "accept" } }

    assert_redirected_to "/crowdbylt/cards/#{run.build_card.id}"
    assert_equal 0, run.result_votes.count
  end

  test "public card view shows result vote counts without result actions" do
    Thread.current[:crowdbylt_test_user] = User.new(8)
    run = staging_ready_run
    run.result_votes.create!(user_gid: "gid://host/User/9", vote: "accept")

    get "/crowdbylt/cards/#{run.build_card.id}"

    assert_response :success
    assert_not_includes response.body, "Review this result"
    assert_includes response.body, "Result votes"
    assert_includes response.body, "Accept"
    assert_not_includes response.body, "Refine"
    assert_not_includes response.body, "Reject"
    assert_includes response.body, ">1<"
  end

  private

  def staging_ready_run
    card = build_card(status: "staging")
    card.build_runs.create!(
      status: "staging_ready",
      staging_url: "https://preview.example.test/builds/1"
    )
  end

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
