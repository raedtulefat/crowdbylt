require "fileutils"
require "open3"

module Crowdbylt
  module Workflow
    class GitWorktreeManager
      class Error < StandardError; end

      def initialize(configuration: Crowdbylt.configuration)
        @configuration = configuration
      end

      def prepare!(card)
        root = File.join(configuration.resolved_worktree_root, "card-#{card.id}")
        FileUtils.mkdir_p(root)

        repositories = configuration.resolved_source_repositories.to_h.transform_values(&:to_s)
        state = {
          "root" => root,
          "branch" => branch_name(card),
          "repositories" => {}
        }

        repositories.each do |key, source_path|
          state["repositories"][key.to_s] = prepare_repository!(key.to_s, source_path, root, state["branch"])
        end

        card.update!(git_state: state)
        state
      end

      def workspace_root(card)
        state = card.git_state.presence || prepare!(card)
        state.fetch("root")
      end

      def commit_all!(card, message)
        state = card.git_state.presence || prepare!(card)
        state.fetch("repositories").each_value do |repository|
          commit_repository!(repository.fetch("worktree_path"), message).tap do |result|
            repository["latest_commit"] = result.fetch("commit")
            repository["changed"] = result.fetch("changed")
          end
        end
        card.update!(git_state: state)
        state
      end

      def merge_all!(card, message)
        state = card.git_state.presence || raise(Error, "CrowdBylt card has no worktree state.")
        merged = {}

        state.fetch("repositories").each do |key, repository|
          source_path = repository.fetch("source_path")
          branch = repository.fetch("branch")
          base_branch = repository.fetch("base_branch")
          ensure_clean!(source_path)
          run_git!(source_path, "checkout", base_branch)
          begin
            run_git!(source_path, "merge", "--no-ff", branch, "-m", "#{message} (#{key})")
          rescue Error
            cleanup_merge_attempt(source_path, base_branch)
            raise
          end
          merged[key] = run_git!(source_path, "rev-parse", "HEAD")
        end

        state["merged_commits"] = merged
        card.update!(git_state: state)
        state
      end

      def preview_merge_all!(card)
        state = card.git_state.presence || raise(Error, "CrowdBylt card has no worktree state.")
        conflicts = {}

        state.fetch("repositories").each do |key, repository|
          source_path = repository.fetch("source_path")
          ensure_clean!(source_path)
          base_branch = repository.fetch("base_branch")
          run_git!(source_path, "checkout", base_branch)
          begin
            run_git!(source_path, "merge", "--no-commit", "--no-ff", repository.fetch("branch"))
          rescue Error
            conflicts[key] = conflict_status(source_path, base_branch, repository.fetch("branch"))
          ensure
            cleanup_merge_attempt(source_path, base_branch)
          end
        end

        conflicts
      end

      def diff_for_release_review(card)
        state = card.git_state.presence || raise(Error, "CrowdBylt card has no worktree state.")

        state.fetch("repositories").map do |key, repository|
          source_path = repository.fetch("source_path")
          branch = repository.fetch("branch")
          base_branch = repository.fetch("base_branch")
          stat = run_git!(source_path, "diff", "--stat", "#{base_branch}...#{branch}")
          patch = run_git!(source_path, "diff", "#{base_branch}...#{branch}")
          ["Repository: #{key}", stat, patch].filter_map(&:presence).join("\n")
        end.filter_map(&:presence).join("\n\n")
      end

      def start_conflict_resolution!(card, conflicts, attempt)
        state = card.git_state.presence || raise(Error, "CrowdBylt card has no worktree state.")

        conflicts.each_key do |key|
          repository = state.fetch("repositories").fetch(key)
          worktree_path = repository.fetch("worktree_path")
          original_branch = repository.fetch("branch")
          resolution_branch = "#{original_branch}-merge-#{attempt}"
          run_git!(worktree_path, "checkout", "-B", resolution_branch, repository.fetch("base_branch"))
          begin
            run_git!(worktree_path, "merge", "--no-commit", "--no-ff", original_branch)
          rescue Error
            repository["branch"] = resolution_branch
            repository["conflict_target_branch"] = original_branch
            repository["latest_commit"] = run_git!(worktree_path, "rev-parse", "HEAD")
          end
        end

        card.update!(git_state: state)
        state
      end

      def finalize_conflict_resolution!(card, message)
        state = card.git_state.presence || raise(Error, "CrowdBylt card has no worktree state.")

        state.fetch("repositories").each do |key, repository|
          next unless repository["conflict_target_branch"].present?

          worktree_path = repository.fetch("worktree_path")
          unresolved = run_git!(worktree_path, "diff", "--name-only", "--diff-filter=U").split("\n").filter_map(&:presence)
          raise Error, "Git conflicts are still unresolved in #{key}: #{unresolved.join(", ")}." if unresolved.any?

          result = commit_repository!(worktree_path, "#{message} (#{key})")
          repository["latest_commit"] = result.fetch("commit")
          repository.delete("conflict_target_branch")
        end

        card.update!(git_state: state)
        state
      end

      private

      attr_reader :configuration

      def prepare_repository!(key, source_path, root, branch)
        source_path = File.expand_path(source_path)
        raise Error, "Source repository does not exist for #{key}." unless Dir.exist?(source_path)

        run_git!(source_path, "rev-parse", "--is-inside-work-tree")
        base_branch = current_branch(source_path)
        base_commit = run_git!(source_path, "rev-parse", "HEAD")
        worktree_path = File.join(root, key)

        unless Dir.exist?(worktree_path)
          if branch_exists?(source_path, branch)
            run_git!(source_path, "worktree", "add", worktree_path, branch)
          else
            run_git!(source_path, "worktree", "add", "-b", branch, worktree_path, "HEAD")
          end
        end

        {
          "source_path" => source_path,
          "worktree_path" => worktree_path,
          "base_branch" => base_branch,
          "base_commit" => base_commit,
          "branch" => branch,
          "latest_commit" => run_git!(worktree_path, "rev-parse", "HEAD")
        }
      end

      def commit_repository!(worktree_path, message)
        status = run_git!(worktree_path, "status", "--porcelain=v1", "--untracked-files=all")
        if status.blank?
          return {
            "commit" => run_git!(worktree_path, "rev-parse", "HEAD"),
            "changed" => false
          }
        end

        run_git!(worktree_path, "add", "-A")
        run_git!(worktree_path, "commit", "-m", message)
        {
          "commit" => run_git!(worktree_path, "rev-parse", "HEAD"),
          "changed" => true
        }
      end

      def ensure_clean!(source_path)
        status = run_git!(source_path, "status", "--porcelain=v1", "--untracked-files=all")
        return if status.blank?

        raise Error, "Source repository has uncommitted changes and cannot be merged safely."
      end

      def current_branch(path)
        branch = run_git!(path, "branch", "--show-current")
        branch.presence || "main"
      end

      def branch_exists?(path, branch)
        run_git!(path, "rev-parse", "--verify", branch)
        true
      rescue Error
        false
      end

      def abort_merge(path)
        run_git!(path, "merge", "--abort")
      rescue Error
        nil
      end

      def cleanup_merge_attempt(path, base_branch)
        abort_merge(path)
        run_git!(path, "reset", "--hard", base_branch)
        run_git!(path, "checkout", base_branch)
      end

      def conflict_status(path, base_branch, branch)
        files = run_git!(path, "diff", "--name-only", "--diff-filter=U").split("\n").filter_map(&:presence)
        status = run_git!(path, "status", "--short")
        {
          "currentBranch" => base_branch,
          "targetBranch" => branch,
          "files" => files,
          "status" => status,
          "summary" => files.any? ? "Merge conflicts in #{files.join(", ")}" : "Git merge failed."
        }
      end

      def branch_name(card)
        title_slug = card.title.to_s.parameterize.presence || "ticket"
        "crowdbylt/#{title_slug}-#{card.id}"
      end

      def run_git!(path, *args)
        stdout, stderr, status = Open3.capture3(
          { "GIT_TERMINAL_PROMPT" => "0" },
          "git",
          "-c",
          "safe.directory=#{path}",
          *args,
          chdir: path
        )
        return stdout.strip if status.success?

        raise Error, stderr.presence || stdout.presence || "git #{args.join(" ")} failed"
      end
    end
  end
end
