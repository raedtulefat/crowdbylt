module Crowdbylt
  module BuildCardsHelper
    def crowdbylt_result_vote_counts(build_run)
      counts = build_run&.result_votes&.group(:vote)&.count || {}

      Crowdbylt::ResultVote::VOTES.index_with { |vote| counts.fetch(vote, 0) }
    end

    def crowdbylt_latest_build_run(build_card)
      build_card.build_runs.order(created_at: :desc).first
    end
  end
end
