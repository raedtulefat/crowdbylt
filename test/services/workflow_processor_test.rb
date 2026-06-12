require "test_helper"

module Crowdbylt
  module Workflow
    class ProcessorTest < ActiveSupport::TestCase
      test "processes queued card through build review and admin acceptance" do
        card = build_card(status: "received")
        processor = Processor.new(
          pi_client: FakePiClient.new,
          worktrees: FakeWorktrees.new
        )

        processor.process(card)

        assert_equal "awaiting_acceptance", card.reload.status
        assert_equal "Implementation plan", card.plan
        assert_equal %w[NEW_PLAN REVIEW_PLAN REVIEW_CODE], card.agent_runs.order(:id).pluck(:prompt_mode)
        assert_equal "completed", card.build_runs.last.status
        assert_equal "completed", card.build_runs.last.builder_status

        card.update!(admin_decision: "accepted", status: "merge_checking")
        processor.process(card)

        assert_equal "accepted", card.reload.status
        assert_equal 1, card.release_candidates.count
        assert_equal({ "website-builder" => "abc123" }, card.release_candidates.last.source_commits)
      end

      private

      class FakePiClient
        def prompt(payload)
          case payload.fetch("prompt_mode")
          when "NEW_PLAN"
            { "status" => "completed", "output_text" => "Implementation plan", "summary" => "Plan created." }
          when "REVIEW_PLAN", "REVIEW_CODE", "REVIEW_RELEASE_CANDIDATE"
            {
              "status" => "completed",
              "output_text" => "approved: true\nsummary: Looks good\nfeedback:",
              "approved" => true,
              "summary" => "Looks good"
            }
          when "BUILD"
            { "status" => "completed", "output_text" => "Built the change.", "logs" => ["build complete"] }
          else
            { "status" => "completed", "output_text" => "Done." }
          end
        end
      end

      class FakeWorktrees
        def prepare!(card)
          state = {
            "root" => "/tmp/crowdbylt-test-worktree",
            "branch" => "crowdbylt/test-#{card.id}",
            "repositories" => {
              "website-builder" => {
                "base_branch" => "main",
                "base_commit" => "base123",
                "branch" => "crowdbylt/test-#{card.id}",
                "worktree_path" => "/tmp/crowdbylt-test-worktree/website-builder"
              }
            }
          }
          card.update!(git_state: state)
          state
        end

        def workspace_root(card)
          card.git_state.presence&.fetch("root") || prepare!(card).fetch("root")
        end

        def commit_all!(card, _message)
          card.git_state
        end

        def preview_merge_all!(_card)
          {}
        end

        def diff_for_release_review(_card)
          "diff --stat"
        end

        def merge_all!(card, _message)
          state = card.git_state
          state["merged_commits"] = { "website-builder" => "abc123" }
          card.update!(git_state: state)
          state
        end
      end
    end
  end
end
