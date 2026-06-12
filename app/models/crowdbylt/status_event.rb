module Crowdbylt
  class StatusEvent < ApplicationRecord
    belongs_to :build_card
    belongs_to :build_run, optional: true

    validates :to_status, presence: true
  end
end
