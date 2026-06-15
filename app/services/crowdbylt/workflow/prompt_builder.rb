require "json"

module Crowdbylt
  module Workflow
    class PromptBuilder
      AGENT_TASKS = {
        "NEW_PLAN" => "Create a concise implementation plan for the ticket.",
        "FIX_PLAN" => "Revise the existing plan using the feedback.",
        "REVIEW_PLAN" => "Review the plan and decide whether it is ready for implementation.",
        "REVIEW_GIT_CONFLICTS" => "Review the Git conflict status and summarize the safest resolution strategy.",
        "RESOLVE_GIT_CONFLICTS" => "Resolve the Git conflicts in the workspace. Leave the repository with no unmerged files.",
        "REVIEW_RELEASE_CANDIDATE" => "Review the release candidate merge context and decide whether it is safe to merge to main.",
        "REVIEW_CODE" => "Review the already-completed code changes and decide whether they are ready to complete. Do not implement, rewrite, or plan more changes during this review."
      }.freeze

      def build_prompt(card, prompt_mode:, workspace_root:)
        if %w[BUILD REBUILD_WITH_FEEDBACK].include?(prompt_mode)
          build_runtime_prompt(card, prompt_mode: prompt_mode, workspace_root: workspace_root)
        else
          build_agent_runtime_prompt(card, prompt_mode: prompt_mode, workspace_root: workspace_root)
        end
      end

      private

      def build_runtime_prompt(card, prompt_mode:, workspace_root:)
        lines = [
          "CrowdBylt build request.",
          "",
          "Project:",
          "- Name: #{Crowdbylt.configuration.project_name}",
          "- Workspace: #{workspace_root}",
          "",
          "Ticket:",
          "- ID: #{card.id}",
          "- Source: crowdbylt",
          "- Title: #{card.title}",
          "",
          "Request:",
          card.description,
          card.plan.present? ? ["", "Approved plan:", card.plan].join("\n") : nil,
          build_feedback(card).present? ? ["", "Build feedback:", build_feedback(card)].join("\n") : nil,
          git_context(card),
          "",
          "Instructions:",
          "- Prompt mode: #{prompt_mode}.",
          prompt_mode == "REBUILD_WITH_FEEDBACK" ? "- Investigate the previous changes on this ticket branch, compare them against the feedback, and make targeted changes that satisfy the feedback." : nil,
          "- Implement the requested change in the selected workspace.",
          "- Run focused checks that fit the change.",
          "- Do not call any external CrowdBylt callback yourself; CrowdBylt handles status updates.",
          "- Summarize what changed, what checks ran, and any remaining blockers."
        ]

        lines.compact.join("\n")
      end

      def build_agent_runtime_prompt(card, prompt_mode:, workspace_root:)
        lines = [
          "CrowdBylt Agent request.",
          "",
          "Prompt mode: #{prompt_mode}",
          "",
          "Project:",
          "- Name: #{Crowdbylt.configuration.project_name}",
          "- Workspace: #{workspace_root}",
          "",
          "Ticket:",
          "- ID: #{card.id}",
          "- Source: crowdbylt",
          "- Title: #{card.title}",
          "",
          "Request:",
          card.description,
          card.plan.present? ? ["", "Current plan:", card.plan].join("\n") : nil,
          feedback_for(card).present? ? ["", "Feedback:", feedback_for(card)].join("\n") : nil,
          git_context(card),
          card.merge_workflow.present? ? ["", "Merge context:", JSON.pretty_generate(card.merge_workflow)].join("\n") : nil,
          "",
          "Task:",
          AGENT_TASKS.fetch(prompt_mode, AGENT_TASKS.fetch("REVIEW_CODE")),
          review_mode?(prompt_mode) ? review_instructions : nil,
          "",
          "Output format:",
          "- Include a concise human-readable response.",
          "- End with a parseable block containing:",
          "approved: true|false",
          "summary: <one sentence>",
          "feedback: <required when approved is false>"
        ]

        lines.compact.join("\n")
      end

      def git_context(card)
        state = card.git_state.presence
        return unless state

        [
          "",
          "Git context:",
          "- Branch: #{state["branch"]}",
          "- Workspace root: #{state["root"]}",
          "- Repositories:",
          repository_lines(state)
        ].flatten.compact.join("\n")
      end

      def repository_lines(state)
        state.fetch("repositories", {}).map do |key, repository|
          "  - #{key}: base #{repository["base_branch"]} at #{repository["base_commit"]}, worktree #{repository["worktree_path"]}"
        end
      end

      def feedback_for(card)
        card.plan_feedback.presence || card.build_feedback.presence || card.release_feedback.presence
      end

      def build_feedback(card)
        card.build_feedback.presence || card.release_feedback.presence
      end

      def review_mode?(prompt_mode)
        prompt_mode.to_s.start_with?("REVIEW_")
      end

      def review_instructions
        [
          "",
          "Review rules:",
          "- Treat this as a read-only review. Do not edit files.",
          "- Inspect the existing workspace or git diff only if needed.",
          "- Always end with the exact parseable block requested below.",
          "- If the requested change is already present and no blocker is found, approve it."
        ].join("\n")
      end
    end
  end
end
