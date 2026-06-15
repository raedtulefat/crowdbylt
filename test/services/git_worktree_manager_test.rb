require "test_helper"

module Crowdbylt
  module Workflow
    class GitWorktreeManagerTest < ActiveSupport::TestCase
      test "preview merge cleans source tree when merge fails without unmerged files" do
        card = build_card(
          git_state: {
            "repositories" => {
              "crowdbylt" => {
                "source_path" => "/tmp/source",
                "base_branch" => "main",
                "branch" => "crowdbylt/test"
              }
            }
          }
        )

        manager = FakePreviewMergeManager.new

        conflicts = manager.preview_merge_all!(card)

        assert_equal "M  README.md", conflicts.fetch("crowdbylt").fetch("status")
        assert_includes manager.commands, ["/tmp/source", ["reset", "--hard", "main"]]
        assert_includes manager.commands, ["/tmp/source", ["checkout", "main"]]
      end

      class FakePreviewMergeManager < GitWorktreeManager
        attr_reader :commands

        def initialize
          super(configuration: nil)
          @commands = []
        end

        private

        def run_git!(path, *args)
          commands << [path, args]

          case args
          when ["status", "--porcelain=v1", "--untracked-files=all"]
            ""
          when ["checkout", "main"]
            ""
          when ["merge", "--no-commit", "--no-ff", "crowdbylt/test"]
            raise Error, "Git merge failed."
          when ["diff", "--name-only", "--diff-filter=U"]
            ""
          when ["status", "--short"]
            "M  README.md"
          when ["merge", "--abort"]
            raise Error, "There is no merge to abort."
          when ["reset", "--hard", "main"]
            ""
          else
            raise "Unexpected git command: #{args.inspect}"
          end
        end
      end
    end
  end
end
