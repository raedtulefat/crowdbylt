module Crowdbylt
  module Workflow
    class QueueManager
      class InvalidTransition < StandardError; end

      QUEUEABLE_STATUSES = %w[submitted voting needs_refinement failed rejected].freeze
      REFINABLE_STATUSES = %w[awaiting_acceptance reviewing_changes release_candidate staging reviewing needs_refinement].freeze
      ACCEPTABLE_STATUSES = %w[awaiting_acceptance release_candidate staging reviewing].freeze

      def initialize(process_job: Crowdbylt::ProcessCardJob)
        @process_job = process_job
      end

      def queue(card, user_gid:, priority_mode: "queued")
        card.with_lock do
          normalized_status = BuildCard.normalize_status(card.status)
          unless QUEUEABLE_STATUSES.include?(normalized_status)
            raise InvalidTransition, "Only submitted, voting, failed, rejected, or refinement cards can be queued."
          end

          transition!(
            card,
            "received",
            detail: "CrowdBylt admin queued this card for pi-coding.",
            attributes: {
              priority_mode: priority_mode.presence || "queued",
              queued_by_gid: user_gid,
              queued_at: Time.current,
              started_at: nil,
              completed_at: nil,
              failed_at: nil,
              admin_decision: nil,
              admin_decision_summary: nil,
              admin_decided_at: nil,
              build_feedback: nil,
              release_feedback: nil,
              last_agent_run_summary: "Queued for pi-coding."
            }
          )
        end
        enqueue(card)
        card.reload
      end

      def refine(card, feedback:, summary: nil)
        feedback = feedback.to_s.strip
        raise InvalidTransition, "Feedback is required." if feedback.blank?

        card.with_lock do
          normalized_status = BuildCard.normalize_status(card.status)
          unless REFINABLE_STATUSES.include?(normalized_status)
            raise InvalidTransition, "Only a reviewable or staged CrowdBylt card can be refined."
          end

          transition!(
            card,
            "building",
            detail: summary.presence || "CrowdBylt admin requested refinement.",
            attributes: {
              build_feedback: feedback,
              release_feedback: nil,
              admin_decision: nil,
              admin_decision_summary: nil,
              admin_decided_at: nil,
              last_agent_run_summary: summary.presence || "CrowdBylt admin requested refinement with feedback."
            }
          )
        end
        enqueue(card)
        card.reload
      end

      def accept(card, summary: nil)
        card.with_lock do
          normalized_status = BuildCard.normalize_status(card.status)
          unless ACCEPTABLE_STATUSES.include?(normalized_status)
            raise InvalidTransition, "Only a staged or reviewed CrowdBylt card can be accepted."
          end

          transition!(
            card,
            "merge_checking",
            detail: summary.presence || "CrowdBylt admin accepted the staged build.",
            attributes: {
              admin_decision: "accepted",
              admin_decision_summary: summary,
              admin_decided_at: Time.current,
              last_agent_run_summary: summary.presence || "CrowdBylt admin accepted the staged build."
            }
          )
        end
        enqueue(card)
        card.reload
      end

      def reject(card, summary: nil)
        card.with_lock do
          transition!(
            card,
            "rejected",
            detail: summary.presence || "CrowdBylt admin rejected the staged build.",
            attributes: {
              admin_decision: "rejected",
              admin_decision_summary: summary,
              admin_decided_at: Time.current,
              completed_at: Time.current,
              last_agent_run_summary: summary.presence || "CrowdBylt admin rejected the staged build."
            }
          )
        end
        card.reload
      end

      def fail(card, summary: nil)
        card.with_lock do
          transition!(
            card,
            "failed",
            detail: summary.presence || "CrowdBylt admin marked this card failed.",
            attributes: {
              failed_at: Time.current,
              last_agent_run_summary: summary.presence || "CrowdBylt admin marked this card failed."
            }
          )
        end
        card.reload
      end

      def delete(card)
        card.with_lock do
          transition!(
            card,
            "deleted",
            detail: "CrowdBylt admin deleted this card.",
            attributes: {
              completed_at: Time.current,
              last_agent_run_summary: "CrowdBylt admin deleted this card."
            }
          )
        end
        card.reload
      end

      private

      attr_reader :process_job

      def transition!(card, status, detail:, attributes: {})
        from_status = BuildCard.normalize_status(card.status)
        card.update!(attributes.merge(status: status))
        card.status_events.create!(
          from_status: from_status,
          to_status: status,
          event_detail: detail,
          callback_required: false
        )
      end

      def enqueue(card)
        process_job.perform_later(card.id)
      end
    end
  end
end
