require "test_helper"

module Crowdbylt
  module Workflow
    class PromptBuilderTest < ActiveSupport::TestCase
      test "code review prompt is explicitly read-only and requires a parseable approval block" do
        card = build_card(
          status: "reviewing_changes",
          plan: "Replace the marker text.",
          git_state: {
            "root" => "/tmp/worktree",
            "branch" => "crowdbylt/test-card",
            "repositories" => {
              "website-builder" => {
                "base_branch" => "main",
                "base_commit" => "abc123",
                "worktree_path" => "/tmp/worktree/website-builder"
              }
            }
          }
        )

        prompt = PromptBuilder.new.build_prompt(card, prompt_mode: "REVIEW_CODE", workspace_root: "/tmp/worktree")

        assert_includes prompt, "Treat this as a read-only review. Do not edit files."
        assert_includes prompt, "Always end with the exact parseable block requested below."
        assert_includes prompt, "approved: true|false"
        assert_includes prompt, "If the requested change is already present and no blocker is found, approve it."
      end
    end
  end
end
