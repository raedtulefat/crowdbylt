require "test_helper"

class SubmissionAndVotingTest < ActionDispatch::IntegrationTest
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

  test "anonymous visitors cannot access submission form" do
    get "/crowdbylt/cards/new"

    assert_redirected_to "/crowdbylt/"
  end

  test "logged in users can submit cards" do
    Thread.current[:crowdbylt_test_user] = User.new(7)

    post "/crowdbylt/cards", params: {
      build_card: {
        title: "Add release notes",
        description: "Publish generated release notes for staged builds.",
        category: "Documentation"
      }
    }

    card = Crowdbylt::BuildCard.order(:created_at).last
    assert_redirected_to "/crowdbylt/cards/#{card.id}"
    assert_equal "Add release notes", card.title
    assert_equal "submitted", card.status
    assert_equal "SubmissionAndVotingTest::User/7", card.submitter_gid
  end

  test "anonymous visitors cannot vote" do
    card = build_card(status: "voting")

    post "/crowdbylt/cards/#{card.id}/vote"

    assert_redirected_to "/crowdbylt/"
    assert_equal 0, card.pre_build_votes.count
  end

  test "first vote on voting card records vote and queues one build run" do
    Thread.current[:crowdbylt_test_user] = User.new(3)
    card = build_card(status: "voting")

    post "/crowdbylt/cards/#{card.id}/vote"

    assert_redirected_to "/crowdbylt/cards/#{card.id}"
    assert_equal 1, card.pre_build_votes.count
    assert_equal 1, card.build_runs.count
    assert_equal "deploying", card.reload.status
    assert_equal "queued", card.build_runs.last.status
  end

  test "duplicate vote is idempotent and does not queue another build run" do
    Thread.current[:crowdbylt_test_user] = User.new(3)
    card = build_card(status: "voting")

    2.times { post "/crowdbylt/cards/#{card.id}/vote" }

    assert_equal 1, card.pre_build_votes.count
    assert_equal 1, card.build_runs.count
  end

  test "non voting card cannot be voted into the build queue" do
    Thread.current[:crowdbylt_test_user] = User.new(3)
    card = build_card(status: "submitted")

    post "/crowdbylt/cards/#{card.id}/vote"

    assert_redirected_to "/crowdbylt/cards/#{card.id}"
    assert_equal 0, card.pre_build_votes.count
    assert_equal 0, card.build_runs.count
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
