module Crowdbylt
  module Workflow
    class Processor
      class WorkflowError < StandardError; end

      REVIEW_ATTEMPT_LIMIT = 2
      MAX_STEPS = 20

      ACTIVE_STATUSES = %w[
        received
        planning
        reviewing_plan
        building
        reviewing_changes
        merge_checking
        conflict_resolution
        release_review
      ].freeze

      def initialize(
        pi_client: Crowdbylt::PiCoding::Client.new,
        prompt_builder: PromptBuilder.new,
        response_parser: AgentResponseParser,
        worktrees: GitWorktreeManager.new
      )
        @pi_client = pi_client
        @prompt_builder = prompt_builder
        @response_parser = response_parser
        @worktrees = worktrees
      end

      def process(card_or_id)
        card = card_or_id.is_a?(BuildCard) ? card_or_id : BuildCard.find(card_or_id)
        MAX_STEPS.times do
          card.reload
          case BuildCard.normalize_status(card.status)
          when "received"
            promote_to_planning(card)
          when "planning"
            run_planning(card)
          when "reviewing_plan"
            run_plan_review(card)
          when "building"
            run_build(card)
          when "reviewing_changes"
            run_code_review(card)
          when "merge_checking", "conflict_resolution", "release_review"
            run_merge_workflow(card)
          else
            break
          end

          break unless ACTIVE_STATUSES.include?(BuildCard.normalize_status(card.reload.status))
        end
        card.reload
      rescue StandardError => error
        fail_card(card, error.message) if defined?(card) && card&.persisted?
        card&.reload
      end

      private

      attr_reader :pi_client, :prompt_builder, :response_parser, :worktrees

      def promote_to_planning(card)
        worktrees.prepare!(card) if card.git_state.blank?
        transition!(
          card,
          "planning",
          detail: "CrowdBylt ticket promoted to planning.",
          attributes: {
            started_at: card.started_at || Time.current,
            last_agent_run_summary: card.git_state.dig("branch").present? ? "Created local branch #{card.git_state.dig("branch")}." : "Prepared local worktrees."
          }
        )
      rescue GitWorktreeManager::Error => error
        fail_card(card, error.message)
      end

      def run_planning(card)
        mode = card.plan_feedback.present? ? "FIX_PLAN" : "NEW_PLAN"
        result = dispatch_agent_run(card, mode)
        if result.fetch(:status) == "failed"
          fail_card(card, result.fetch(:failure_summary))
          return
        end

        card.update!(
          plan: result.fetch(:output_text),
          plan_feedback: nil,
          last_agent_run_summary: result[:summary].presence || (mode == "FIX_PLAN" ? "Plan adjusted." : "Plan created.")
        )
        transition!(card, "reviewing_plan", detail: "Plan is ready for review.")
      end

      def run_plan_review(card)
        if card.plan.blank?
          transition!(card, "planning", detail: "Plan was missing; returning to planning.")
          return
        end
        if attempts_for(card, "REVIEW_PLAN") >= REVIEW_ATTEMPT_LIMIT
          fail_card(card, card.plan_feedback.presence || "Plan review did not approve the plan within the review limit.")
          return
        end

        result = dispatch_agent_run(card, "REVIEW_PLAN")
        if result.fetch(:status) == "failed"
          fail_card(card, result.fetch(:failure_summary))
          return
        end

        if result[:approved]
          card.update!(last_agent_run_summary: result[:summary].presence || "Plan approved.")
          transition!(card, "building", detail: "Plan approved for implementation.")
        else
          card.update!(
            plan_feedback: result[:feedback].presence || result.fetch(:output_text),
            last_agent_run_summary: result[:summary].presence || "Plan needs changes."
          )
          transition!(card, "planning", detail: "Plan review requested changes.")
        end
      end

      def run_build(card)
        if card.plan.blank?
          transition!(card, "planning", detail: "Approved plan was missing; returning to planning.")
          return
        end

        workspace_root = worktrees.workspace_root(card)
        mode = card.build_feedback.present? || card.release_feedback.present? ? "REBUILD_WITH_FEEDBACK" : "BUILD"
        prompt = prompt_builder.build_prompt(card, prompt_mode: mode, workspace_root: workspace_root)
        build_run = card.build_runs.create!(
          status: "building",
          prompt_mode: mode,
          builder_status: "running",
          prompt_text: prompt,
          input_payload: prompt_payload(card, mode, prompt, workspace_root),
          started_at: Time.current
        )

        result = nil
        logs = []
        REVIEW_ATTEMPT_LIMIT.times do |index|
          logs << "Retrying builder agent after failed attempt #{index}/#{REVIEW_ATTEMPT_LIMIT}." if index.positive?
          result = dispatch_build_prompt(card, build_run, mode, prompt, workspace_root)
          logs.concat(Array(result[:logs]))
          break unless result[:status] == "failed"
        end

        if result.blank? || result[:status] == "failed"
          failure_summary = result&.fetch(:failure_summary, nil).presence || "Builder agent did not return a result."
          build_run.update!(status: "failed", builder_status: "failed", failure_message: failure_summary, logs: logs, finished_at: Time.current)
          fail_card(card, failure_summary, build_run: build_run)
          return
        end

        worktrees.commit_all!(card, "Build CrowdBylt card #{card.id}")
        preview = start_preview(card, build_run, workspace_root)
        build_run.update!(
          status: "completed",
          builder_status: "completed",
          output_text: result[:output_text],
          staging_url: preview[:url].presence || result[:test_url],
          logs: logs,
          finished_at: Time.current
        )
        card.update!(
          build_feedback: nil,
          release_feedback: nil,
          last_agent_run_summary: "Builder completed changes; ready for code review."
        )
        transition!(card, "reviewing_changes", detail: "Builder completed changes; code review is next.", build_run: build_run)
      rescue GitWorktreeManager::Error => error
        build_run&.update!(status: "failed", builder_status: "failed", failure_message: error.message, finished_at: Time.current)
        fail_card(card, error.message, build_run: build_run)
      end

      def run_code_review(card)
        if attempts_for(card, "REVIEW_CODE") >= REVIEW_ATTEMPT_LIMIT
          fail_card(card, card.build_feedback.presence || "Code review did not approve the changes within the review limit.")
          return
        end

        result = dispatch_agent_run(card, "REVIEW_CODE")
        if result.fetch(:status) == "failed"
          fail_card(card, result.fetch(:failure_summary))
          return
        end

        if result[:approved]
          card.update!(last_agent_run_summary: result[:summary].presence || "Code changes approved.")
          transition!(card, "awaiting_acceptance", detail: "Code changes approved; waiting for admin acceptance.")
        else
          card.update!(
            build_feedback: result[:feedback].presence || result.fetch(:output_text),
            last_agent_run_summary: result[:summary].presence || "Code changes need rebuild."
          )
          transition!(card, "building", detail: "Code review requested a rebuild.")
        end
      end

      def run_merge_workflow(card)
        unless card.admin_decision == "accepted"
          transition!(card, "awaiting_acceptance", detail: "Waiting for admin acceptance before merge.")
          return
        end

        workflow = card.merge_workflow.presence || {}
        attempt_limit = workflow.fetch("attemptLimit", REVIEW_ATTEMPT_LIMIT)
        attempt = workflow.fetch("attempts", 0).to_i + 1
        if attempt > attempt_limit
          fail_card(card, "Merge workflow did not complete within the retry limit.")
          return
        end

        transition!(
          card,
          "merge_checking",
          detail: "Checking whether the staged branch can merge.",
          attributes: {
            merge_workflow: workflow.merge(
              "attempts" => attempt,
              "attemptLimit" => attempt_limit,
              "status" => "checking",
              "updatedAt" => Time.current.iso8601
            ),
            last_agent_run_summary: "Checking whether the staged branch can merge."
          }
        )

        conflicts = worktrees.preview_merge_all!(card)
        handle_conflicts(card, conflicts, attempt, attempt_limit) if conflicts.present?
        return if BuildCard.normalize_status(card.reload.status) == "failed"

        diff = worktrees.diff_for_release_review(card)
        transition!(
          card,
          "release_review",
          detail: "Reviewing release candidate before merging.",
          attributes: {
            merge_workflow: card.merge_workflow.merge(
              "attempts" => attempt,
              "attemptLimit" => attempt_limit,
              "status" => "release_review",
              "lastSummary" => diff.to_s.first(6000),
              "updatedAt" => Time.current.iso8601
            ),
            last_agent_run_summary: "Reviewing release candidate before merging."
          }
        )

        review = dispatch_agent_run(card, "REVIEW_RELEASE_CANDIDATE")
        if review.fetch(:status) == "failed"
          fail_card(card, review.fetch(:failure_summary))
          return
        end

        if review[:approved]
          finish_merge(card)
        elsif attempts_for(card, "REVIEW_RELEASE_CANDIDATE") >= attempt_limit
          fail_card(card, review[:feedback].presence || review.fetch(:output_text))
        else
          card.update!(
            release_feedback: review[:feedback].presence || review.fetch(:output_text),
            last_agent_run_summary: review[:summary].presence || "Release candidate needs rebuild."
          )
          transition!(card, "building", detail: "Release review requested a rebuild.")
        end
      rescue GitWorktreeManager::Error => error
        fail_card(card, error.message)
      end

      def handle_conflicts(card, conflicts, attempt, attempt_limit)
        transition!(
          card,
          "conflict_resolution",
          detail: "Merge conflicts need resolution.",
          attributes: {
            merge_workflow: card.merge_workflow.merge(
              "attempts" => attempt,
              "attemptLimit" => attempt_limit,
              "status" => "conflict_resolution",
              "lastConflict" => conflicts,
              "lastSummary" => conflicts.values.map { |conflict| conflict["summary"] }.join("\n"),
              "updatedAt" => Time.current.iso8601
            ),
            last_agent_run_summary: conflicts.values.map { |conflict| conflict["summary"] }.join("\n")
          }
        )

        review = dispatch_agent_run(card, "REVIEW_GIT_CONFLICTS")
        if review.fetch(:status) == "failed"
          fail_card(card, review.fetch(:failure_summary))
          return
        end

        worktrees.start_conflict_resolution!(card, conflicts, attempt)
        resolution = dispatch_agent_run(card, "RESOLVE_GIT_CONFLICTS")
        if resolution.fetch(:status) == "failed"
          fail_card(card, resolution.fetch(:failure_summary))
          return
        end

        worktrees.finalize_conflict_resolution!(card, "Resolve CrowdBylt merge conflicts for card #{card.id}")
      rescue GitWorktreeManager::Error => error
        fail_card(card, error.message)
      end

      def finish_merge(card)
        state = worktrees.merge_all!(card, "Merge CrowdBylt card #{card.id}")
        candidate = card.release_candidates.create!(
          source_commits: state.fetch("merged_commits", {}),
          accepted_at: Time.current
        )
        transition!(
          card,
          "accepted",
          detail: "Merged to main and recorded a release candidate.",
          attributes: {
            completed_at: Time.current,
            merge_workflow: card.merge_workflow.merge(
              "status" => "ready",
              "releaseCandidateId" => candidate.id,
              "lastSummary" => "Merged to main and recorded a release candidate.",
              "updatedAt" => Time.current.iso8601
            ),
            last_agent_run_summary: "Merged to main and recorded a release candidate."
          }
        )
      end

      def dispatch_agent_run(card, prompt_mode)
        workspace_root = worktrees.workspace_root(card)
        prompt = prompt_builder.build_prompt(card, prompt_mode: prompt_mode, workspace_root: workspace_root)
        agent_run = card.agent_runs.create!(
          prompt_mode: prompt_mode,
          input_context: prompt_payload(card, prompt_mode, prompt, workspace_root),
          started_at: Time.current
        )
        response = pi_client.prompt(agent_run.input_context)
        output_text = output_text_from(response)
        parsed = parse_agent_response(output_text)
        result = {
          status: status_from(response, default: "completed"),
          output_text: output_text,
          approved: boolean_value(response_value(response, "approved"), parsed[:approved]),
          feedback: response_value(response, "feedback").presence || parsed[:feedback],
          summary: response_value(response, "summary").presence || parsed[:summary],
          failure_summary: response_value(response, "failure_summary").presence || response_value(response, "failureSummary")
        }
        if result[:status] == "failed"
          agent_run.update!(
            status: "failed",
            output_text: output_text,
            failure_summary: result[:failure_summary].presence || "pi-coding agent failed.",
            finished_at: Time.current
          )
        else
          agent_run.update!(
            status: "completed",
            output_text: output_text,
            approved: result[:approved],
            feedback: result[:feedback],
            summary: result[:summary],
            finished_at: Time.current
          )
        end
        result
      rescue Crowdbylt::PiCoding::Client::Error, StandardError => error
        agent_run&.update!(status: "failed", failure_summary: error.message, finished_at: Time.current)
        { status: "failed", failure_summary: error.message, output_text: "" }
      end

      def dispatch_build_prompt(card, build_run, prompt_mode, prompt, workspace_root)
        response = pi_client.prompt(prompt_payload(card, prompt_mode, prompt, workspace_root, build_run: build_run))
        {
          status: status_from(response, default: "completed"),
          output_text: output_text_from(response),
          test_url: response_value(response, "test_url").presence || response_value(response, "testUrl"),
          logs: Array(response_value(response, "logs")),
          failure_summary: response_value(response, "failure_summary").presence || response_value(response, "failureSummary")
        }
      rescue Crowdbylt::PiCoding::Client::Error, StandardError => error
        {
          status: "failed",
          output_text: "",
          logs: [],
          failure_summary: error.message
        }
      end

      def start_preview(card, build_run, workspace_root)
        return {} unless Crowdbylt.configuration.preview_command.present? || Crowdbylt.configuration.preview_container_image.present?

        response = pi_client.start_preview(
          card_id: card.id,
          build_run_id: build_run.id,
          workspace_root: workspace_root,
          command: Crowdbylt.configuration.preview_command,
          image: Crowdbylt.configuration.preview_container_image
        )
        url = response_value(response, "url")
        container_name = response_value(response, "container_name").presence || response_value(response, "containerName")
        if container_name.present?
          card.preview_containers.create!(
            build_run: build_run,
            container_name: container_name,
            status: response_value(response, "status").presence || "running",
            url: url,
            metadata: response
          )
        end
        { url: url }
      rescue Crowdbylt::PiCoding::Client::Error
        {}
      end

      def prompt_payload(card, prompt_mode, prompt, workspace_root, build_run: nil)
        {
          "prompt_mode" => prompt_mode,
          "title" => "CrowdBylt #{prompt_mode}: #{card.title}",
          "message" => prompt,
          "workspace_root" => workspace_root,
          "session_id" => ["crowdbylt", card.id, build_run&.id, prompt_mode.downcase].compact.join("-"),
          "card" => {
            "id" => card.id,
            "title" => card.title,
            "description" => card.description,
            "status" => card.status,
            "source" => "crowdbylt",
            "plan" => card.plan,
            "feedback" => card.build_feedback.presence || card.release_feedback.presence || card.plan_feedback
          },
          "build_run" => build_run ? { "id" => build_run.id, "status" => build_run.status } : nil
        }.compact
      end

      def attempts_for(card, prompt_mode)
        card.agent_runs.where(prompt_mode: prompt_mode, status: "completed").count
      end

      def transition!(card, status, detail:, build_run: nil, attributes: {})
        from_status = BuildCard.normalize_status(card.status)
        card.update!(attributes.merge(status: status))
        card.status_events.create!(
          build_run: build_run,
          from_status: from_status,
          to_status: status,
          event_detail: detail,
          callback_required: false
        )
      end

      def fail_card(card, message, build_run: nil)
        transition!(
          card,
          "failed",
          detail: message,
          build_run: build_run,
          attributes: {
            failed_at: Time.current,
            last_agent_run_summary: message
          }
        )
      end

      def status_from(response, default:)
        status = response_value(response, "status").to_s
        %w[completed failed running].include?(status) ? status : default
      end

      def output_text_from(response)
        response_value(response, "output_text").presence ||
          response_value(response, "outputText").presence ||
          response_value(response, "message").presence ||
          text_from_messages(response_value(response, "messages")).presence ||
          Array(response_value(response, "logs")).join("\n").presence ||
          "pi-coding completed."
      end

      def text_from_messages(messages)
        return unless messages.is_a?(Array)

        messages.reverse_each do |message|
          return message if message.is_a?(String) && message.present?
          next unless message.respond_to?(:[])

          text = message["text"] || message[:text] || text_from_content(message["content"] || message[:content])
          return text if text.present?
        end
        nil
      end

      def text_from_content(content)
        return content if content.is_a?(String)
        return unless content.is_a?(Array)

        content.filter_map do |entry|
          if entry.is_a?(String)
            entry
          elsif entry.respond_to?(:[])
            entry["text"] || entry[:text] || entry["content"] || entry[:content]
          end
        end.join("\n")
      end

      def response_value(response, key)
        return unless response.respond_to?(:[])

        response[key.to_s] || response[key.to_sym]
      end

      def boolean_value(value, default)
        return true if value == true || value.to_s.downcase == "true"
        return false if value == false || value.to_s.downcase == "false"

        default
      end

      def parse_agent_response(output_text)
        if response_parser.respond_to?(:parse)
          response_parser.parse(output_text)
        elsif response_parser.respond_to?(:call)
          response_parser.call(output_text)
        else
          {}
        end
      end
    end
  end
end
