module Crowdbylt
  class PreBuildVote < ApplicationRecord
    self.table_name = "crowdbylt_pre_build_votes"

    belongs_to :build_card

    validates :user_gid, presence: true
    validates :user_gid, uniqueness: { scope: :build_card_id }
  end
end
