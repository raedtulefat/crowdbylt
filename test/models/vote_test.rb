require "test_helper"

module Crowdbylt
  class VoteTest < ActiveSupport::TestCase
    test "pre build votes are unique per user and card" do
      card = build_card

      card.pre_build_votes.create!(user_gid: "gid://host/User/1")
      duplicate = card.pre_build_votes.new(user_gid: "gid://host/User/1")

      assert_not duplicate.valid?
      assert_includes duplicate.errors[:user_gid], "has already been taken"
    end

    test "result votes are unique per user and build run" do
      run = build_card.build_runs.create!(status: "staging_ready")

      run.result_votes.create!(user_gid: "gid://host/User/1", vote: "accept")
      duplicate = run.result_votes.new(user_gid: "gid://host/User/1", vote: "accept")

      assert_not duplicate.valid?
      assert_includes duplicate.errors[:user_gid], "has already been taken"
    end

    test "result vote must use an allowed value" do
      vote = build_card.build_runs.create!(status: "staging_ready")
                       .result_votes
                       .new(user_gid: "gid://host/User/1", vote: "refine")

      assert_not vote.valid?
      assert_includes vote.errors[:vote], "is not included in the list"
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
