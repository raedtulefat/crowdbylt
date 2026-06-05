require "test_helper"

module Crowdbylt
  class BuildRunTest < ActiveSupport::TestCase
    test "validates callback lifecycle status" do
      run = build_card.build_runs.new(status: "accepted")

      assert_not run.valid?
      assert_includes run.errors[:status], "is not included in the list"
    end

    test "callback events require a valid state and payload" do
      event = build_card.build_runs.create!(status: "queued")
                        .callback_events
                        .new(state: "accepted", payload: nil)

      assert_not event.valid?
      assert_includes event.errors[:state], "is not included in the list"
      assert_includes event.errors[:payload], "can't be blank"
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
end
