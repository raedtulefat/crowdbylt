require "test_helper"

module Crowdbylt
  class BuildCardTest < ActiveSupport::TestCase
    test "validates required card fields and lifecycle status" do
      card = BuildCard.new(status: "unknown")

      assert_not card.valid?
      assert_includes card.errors[:title], "can't be blank"
      assert_includes card.errors[:description], "can't be blank"
      assert_includes card.errors[:submitter_gid], "can't be blank"
      assert_includes card.errors[:status], "is not included in the list"
    end

    test "collects votes build runs result votes and callback events" do
      card = build_card
      run = card.build_runs.create!(status: "queued")
      pre_vote = card.pre_build_votes.create!(user_gid: "gid://host/User/2")
      result_vote = run.result_votes.create!(user_gid: "gid://host/User/2", vote: "accept")
      callback = run.callback_events.create!(state: "queued", payload: { "status" => "queued" })

      assert_equal [pre_vote], card.pre_build_votes.to_a
      assert_equal [run], card.build_runs.to_a
      assert_equal [result_vote], card.result_votes.to_a
      assert_equal [callback], card.callback_events.to_a
    end

    private

    def build_card(attributes = {})
      BuildCard.create!(
        {
          title: "Add workspace planning",
          description: "Let the community request a focused workspace planning view.",
          status: "submitted",
          submitter_gid: "gid://host/User/1"
        }.merge(attributes)
      )
    end
  end
end
