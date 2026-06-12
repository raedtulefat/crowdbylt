require "test_helper"

module Crowdbylt
  class StageActionsTest < ActionDispatch::IntegrationTest
    User = Struct.new(:id, :admin)

    setup do
      Thread.current[:crowdbylt_test_user] = User.new(1, false)
      Crowdbylt.configure do |config|
        config.current_user { Thread.current[:crowdbylt_test_user] }
        config.admin { |user| user&.admin }
      end
    end

    teardown do
      Thread.current[:crowdbylt_test_user] = nil
      load Rails.root.join("config/initializers/crowdbylt.rb")
    end

    test "public stage action route is not exposed" do
      card = BuildCard.create!(
        title: "Office pathing request",
        description: "Make office agents route around desks.",
        category: "Game mechanics",
        status: "submitted",
        submitter_gid: "test/User/1"
      )

      post "/crowdbylt/cards/#{card.id}/stage_action", params: { stage_action: "advance" }

      assert_response :not_found
      assert_equal "submitted", card.reload.status
    end

    test "admin queue action moves submitted card to received" do
      Thread.current[:crowdbylt_test_user] = User.new(1, true)
      card = BuildCard.create!(
        title: "Queued request",
        description: "Queue through the admin workflow.",
        category: "Game mechanics",
        status: "submitted",
        submitter_gid: "test/User/1"
      )

      post "/crowdbylt/admin/cards/#{card.id}/queue"

      assert_redirected_to "/crowdbylt/admin/cards/#{card.id}"
      assert_equal "received", card.reload.status
      assert_equal "queued", card.priority_mode
      assert_equal 1, card.status_events.where(to_status: "received").count
    end

    test "admin accept action starts merge checking locally" do
      Thread.current[:crowdbylt_test_user] = User.new(1, true)
      card = BuildCard.create!(
        title: "Accepted request",
        description: "Accept through the admin workflow.",
        category: "Game mechanics",
        status: "awaiting_acceptance",
        submitter_gid: "test/User/1"
      )

      post "/crowdbylt/admin/cards/#{card.id}/accept", params: { summary: "Looks good" }

      assert_redirected_to "/crowdbylt/admin/cards/#{card.id}"
      assert_equal "merge_checking", card.reload.status
      assert_equal "accepted", card.admin_decision
      assert_equal "Looks good", card.admin_decision_summary
    end
  end
end
