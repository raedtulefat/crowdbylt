require "test_helper"

module Crowdbylt
  class BuildPromptRendererTest < ActiveSupport::TestCase
    setup do
      Crowdbylt.configure do |config|
        config.project_name = "Demo Project"
        config.project_url = "https://demo.example.test"
        config.mount_path = "/crowdbylt"
        config.callback_secret = "test-callback-value"
      end
    end

    teardown do
      load Rails.root.join("config/initializers/crowdbylt.rb")
    end

    test "renders stable prompt text for the same build run inputs" do
      card = build_card(
        title: "Add keyboard remapping",
        description: "Let players remap movement keys.",
        category: "Controls",
        status: "queued"
      )
      run = card.build_runs.create!(status: "queued")

      first = BuildPromptRenderer.new(run).render
      second = BuildPromptRenderer.new(run).render

      assert_equal first, second
      assert_includes first, "Demo Project"
      assert_includes first, "Workspace:"
      assert_includes first, "Add keyboard remapping"
      assert_includes first, "Let players remap movement keys."
      assert_includes first, "Prompt mode: BUILD"
      assert_includes first, "Do not call any external CrowdBylt callback yourself"
    end

    test "does not include callback secret value" do
      run = build_card(status: "queued").build_runs.create!(status: "queued")

      prompt = BuildPromptRenderer.new(run).render

      assert_includes prompt, "CrowdBylt build request"
      assert_not_includes prompt, "test-callback-value"
    end

    test "stores prompt text when queued build run is created" do
      run = build_card(status: "queued").build_runs.create!(status: "queued")

      assert_includes run.reload.prompt_text, "CrowdBylt build request"
      assert_includes run.prompt_text, "Ticket:"
      assert_includes run.prompt_text, "ID: #{run.build_card.id}"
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
