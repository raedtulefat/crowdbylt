module Crowdbylt
  class BuildRun < ApplicationRecord
    STATUSES = %w[
      queued
      received
      planning
      reviewing_plan
      building
      reviewing_changes
      under_review
      staging_ready
      failed
    ].freeze

    belongs_to :build_card
    has_many :result_votes, dependent: :destroy
    has_many :callback_events, dependent: :destroy

    after_create :store_prompt_text, if: :queued_without_prompt?

    validates :status, presence: true, inclusion: { in: STATUSES }

    def render_prompt_text
      BuildPromptRenderer.new(self).render
    end

    def pi_command_ticket_id
      self[:pi_command_ticket_id] if has_attribute?(:pi_command_ticket_id)
    end

    def pi_command_ticket_id=(value)
      self[:pi_command_ticket_id] = value if has_attribute?(:pi_command_ticket_id)
    end

    def pi_command_project_id
      self[:pi_command_project_id] if has_attribute?(:pi_command_project_id)
    end

    def pi_command_project_id=(value)
      self[:pi_command_project_id] = value if has_attribute?(:pi_command_project_id)
    end

    private

    def queued_without_prompt?
      status == "queued" && prompt_text.blank?
    end

    def store_prompt_text
      update_column(:prompt_text, render_prompt_text)
    end
  end
end
