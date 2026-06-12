require "test_helper"

module Crowdbylt
  class StageFlowTest < ActiveSupport::TestCase
    setup do
    end

    teardown do
      load Rails.root.join("config/initializers/crowdbylt.rb")
    end

    test "move card resets advances and reverses through stages" do
      card = create_card(status: "submitted")

      assert_equal "received", StageFlow.move_card(card.id, 1).status
      assert_equal "submitted", StageFlow.move_card(card.id, -1).status
      assert_equal "received", StageFlow.move_card(card.id, [1]).status
      assert_equal "submitted", StageFlow.move_card(card.id, 0).status
    end

    test "placeholder votes do not queue or advance the voting card" do
      card = create_card(status: "voting")
      flow = StageFlow.new

      9.times { flow.perform_action(card.id, "vote") }
      assert_equal "voting", card.reload.status
      assert_equal 9, StageFlow.vote_count(card)

      flow.perform_action(card.id, "vote")
      assert_equal "voting", card.reload.status
      assert_equal 10, StageFlow.vote_count(card)
      assert_equal 0, card.build_runs.count
    end

    test "advance is no longer a public stage action" do
      card = create_card(status: "submitted")

      assert_raises(ArgumentError) { StageFlow.new.perform_action(card.id, "advance") }
      assert_equal "submitted", card.reload.status
      assert_equal 0, card.build_runs.count
    end

    test "failed cards use terminal display stage without changing normal progression" do
      failed = create_card(status: "failed")
      stage = StageFlow.stage_for(failed)

      assert_equal "Failed", stage.label
      assert_equal "none", stage.action_kind

      deploying = create_card(status: "deploying")
      assert_equal "completed", StageFlow.move_card(deploying.id, 1).status
    end

    private

    def create_card(status:)
      BuildCard.create!(
        title: "Office pathing request",
        description: "Make office agents route around desks.",
        category: "Game mechanics",
        status: status,
        submitter_gid: "test/User/1"
      )
    end
  end
end
