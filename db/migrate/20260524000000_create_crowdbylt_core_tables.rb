class CreateCrowdbyltCoreTables < ActiveRecord::Migration[7.1]
  def change
    create_table :crowdbylt_build_cards do |t|
      t.string :title, null: false
      t.text :description, null: false
      t.string :category
      t.string :status, null: false, default: "submitted"
      t.string :submitter_gid, null: false

      t.timestamps
    end

    add_index :crowdbylt_build_cards, :status
    add_index :crowdbylt_build_cards, :submitter_gid

    create_table :crowdbylt_pre_build_votes do |t|
      t.references :build_card, null: false, foreign_key: { to_table: :crowdbylt_build_cards }
      t.string :user_gid, null: false

      t.timestamps
    end

    add_index :crowdbylt_pre_build_votes,
              %i[build_card_id user_gid],
              unique: true,
              name: "idx_crowdbylt_pre_votes_unique_user"

    create_table :crowdbylt_build_runs do |t|
      t.references :build_card, null: false, foreign_key: { to_table: :crowdbylt_build_cards }
      t.string :status, null: false, default: "queued"
      t.text :prompt_text
      t.string :staging_url
      t.text :failure_message

      t.timestamps
    end

    add_index :crowdbylt_build_runs, :status

    create_table :crowdbylt_result_votes do |t|
      t.references :build_run, null: false, foreign_key: { to_table: :crowdbylt_build_runs }
      t.string :user_gid, null: false
      t.string :vote, null: false

      t.timestamps
    end

    add_index :crowdbylt_result_votes,
              %i[build_run_id user_gid],
              unique: true,
              name: "idx_crowdbylt_result_votes_unique_user"
    add_index :crowdbylt_result_votes, :vote

    create_table :crowdbylt_callback_events do |t|
      t.references :build_run, null: false, foreign_key: { to_table: :crowdbylt_build_runs }
      t.string :state, null: false
      t.json :payload, null: false, default: {}
      t.text :summary

      t.timestamps
    end

    add_index :crowdbylt_callback_events, :state
  end
end
