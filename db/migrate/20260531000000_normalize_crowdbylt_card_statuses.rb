class NormalizeCrowdbyltCardStatuses < ActiveRecord::Migration[7.1]
  STATUS_RENAMES = {
    "under_review" => "reviewing",
    "buildable" => "voting",
    "queued" => "deploying",
    "building" => "bylding",
    "staging_ready" => "staging"
  }.freeze

  def up
    STATUS_RENAMES.each do |old_status, new_status|
      execute <<~SQL.squish
        UPDATE crowdbylt_build_cards
        SET status = #{quote(new_status)}
        WHERE status = #{quote(old_status)}
      SQL
    end
  end

  def down
    STATUS_RENAMES.invert.each do |new_status, old_status|
      execute <<~SQL.squish
        UPDATE crowdbylt_build_cards
        SET status = #{quote(old_status)}
        WHERE status = #{quote(new_status)}
      SQL
    end
  end
end
