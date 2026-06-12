class AddInHousePiCodingWorkflowToCrowdbylt < ActiveRecord::Migration[7.1]
  def change
    change_table :crowdbylt_build_cards, bulk: true do |t|
      t.string :priority_mode, null: false, default: "queued"
      t.string :queued_by_gid
      t.datetime :queued_at
      t.datetime :started_at
      t.datetime :completed_at
      t.datetime :failed_at
      t.text :plan
      t.text :plan_feedback
      t.text :build_feedback
      t.text :release_feedback
      t.text :last_agent_run_summary
      t.string :admin_decision
      t.text :admin_decision_summary
      t.datetime :admin_decided_at
      t.json :git_state, null: false, default: {}
      t.json :merge_workflow, null: false, default: {}
    end

    add_index :crowdbylt_build_cards, :priority_mode unless index_exists?(:crowdbylt_build_cards, :priority_mode)
    add_index :crowdbylt_build_cards, :queued_at unless index_exists?(:crowdbylt_build_cards, :queued_at)

    change_table :crowdbylt_build_runs, bulk: true do |t|
      t.string :prompt_mode
      t.string :builder_status
      t.json :input_payload, null: false, default: {}
      t.json :logs, null: false, default: []
      t.text :output_text
      t.datetime :started_at
      t.datetime :finished_at
    end

    add_index :crowdbylt_build_runs, :builder_status unless index_exists?(:crowdbylt_build_runs, :builder_status)
    add_index :crowdbylt_build_runs, :prompt_mode unless index_exists?(:crowdbylt_build_runs, :prompt_mode)

    create_table :crowdbylt_agent_runs do |t|
      t.references :build_card, null: false, foreign_key: { to_table: :crowdbylt_build_cards }
      t.references :build_run, null: true, foreign_key: { to_table: :crowdbylt_build_runs }
      t.string :prompt_mode, null: false
      t.string :status, null: false, default: "running"
      t.json :input_context, null: false, default: {}
      t.text :output_text
      t.boolean :approved
      t.text :feedback
      t.text :summary
      t.text :failure_summary
      t.datetime :started_at, null: false
      t.datetime :finished_at

      t.timestamps
    end

    add_index :crowdbylt_agent_runs, :prompt_mode
    add_index :crowdbylt_agent_runs, :status

    create_table :crowdbylt_status_events do |t|
      t.references :build_card, null: false, foreign_key: { to_table: :crowdbylt_build_cards }
      t.references :build_run, null: true, foreign_key: { to_table: :crowdbylt_build_runs }
      t.string :from_status
      t.string :to_status, null: false
      t.text :event_detail
      t.boolean :callback_required, null: false, default: false
      t.datetime :callback_attempted_at
      t.string :callback_status

      t.timestamps
    end

    add_index :crowdbylt_status_events, :to_status

    create_table :crowdbylt_preview_containers do |t|
      t.references :build_card, null: false, foreign_key: { to_table: :crowdbylt_build_cards }
      t.references :build_run, null: true, foreign_key: { to_table: :crowdbylt_build_runs }
      t.string :container_name, null: false
      t.string :status, null: false, default: "created"
      t.string :url
      t.json :metadata, null: false, default: {}
      t.datetime :started_at
      t.datetime :stopped_at

      t.timestamps
    end

    add_index :crowdbylt_preview_containers, :container_name, unique: true
    add_index :crowdbylt_preview_containers, :status

    create_table :crowdbylt_release_candidates do |t|
      t.references :build_card, null: false, foreign_key: { to_table: :crowdbylt_build_cards }
      t.string :status, null: false, default: "ready"
      t.json :source_commits, null: false, default: {}
      t.datetime :accepted_at, null: false

      t.timestamps
    end

    add_index :crowdbylt_release_candidates, :status
  end
end
