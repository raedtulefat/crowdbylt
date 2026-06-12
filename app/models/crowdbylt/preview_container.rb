module Crowdbylt
  class PreviewContainer < ApplicationRecord
    STATUSES = %w[created running stopped failed].freeze

    belongs_to :build_card
    belongs_to :build_run, optional: true

    validates :container_name, :status, presence: true
    validates :container_name, uniqueness: true
    validates :status, inclusion: { in: STATUSES }
  end
end
