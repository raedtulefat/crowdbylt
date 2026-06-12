# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[7.1].define(version: 2026_06_05_000000) do
  create_table "crowdbylt_agent_runs", force: :cascade do |t|
    t.integer "build_card_id", null: false
    t.integer "build_run_id"
    t.string "prompt_mode", null: false
    t.string "status", default: "running", null: false
    t.json "input_context", default: {}, null: false
    t.text "output_text"
    t.boolean "approved"
    t.text "feedback"
    t.text "summary"
    t.text "failure_summary"
    t.datetime "started_at", null: false
    t.datetime "finished_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["build_card_id"], name: "index_crowdbylt_agent_runs_on_build_card_id"
    t.index ["build_run_id"], name: "index_crowdbylt_agent_runs_on_build_run_id"
    t.index ["prompt_mode"], name: "index_crowdbylt_agent_runs_on_prompt_mode"
    t.index ["status"], name: "index_crowdbylt_agent_runs_on_status"
  end

  create_table "crowdbylt_build_cards", force: :cascade do |t|
    t.string "title", null: false
    t.text "description", null: false
    t.string "category"
    t.string "status", default: "submitted", null: false
    t.string "submitter_gid", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "priority_mode", default: "queued", null: false
    t.string "queued_by_gid"
    t.datetime "queued_at"
    t.datetime "started_at"
    t.datetime "completed_at"
    t.datetime "failed_at"
    t.text "plan"
    t.text "plan_feedback"
    t.text "build_feedback"
    t.text "release_feedback"
    t.text "last_agent_run_summary"
    t.string "admin_decision"
    t.text "admin_decision_summary"
    t.datetime "admin_decided_at"
    t.json "git_state", default: {}, null: false
    t.json "merge_workflow", default: {}, null: false
    t.index ["priority_mode"], name: "index_crowdbylt_build_cards_on_priority_mode"
    t.index ["queued_at"], name: "index_crowdbylt_build_cards_on_queued_at"
    t.index ["status"], name: "index_crowdbylt_build_cards_on_status"
    t.index ["submitter_gid"], name: "index_crowdbylt_build_cards_on_submitter_gid"
  end

  create_table "crowdbylt_build_runs", force: :cascade do |t|
    t.integer "build_card_id", null: false
    t.string "status", default: "queued", null: false
    t.text "prompt_text"
    t.string "staging_url"
    t.text "failure_message"
    t.string "pi_command_ticket_id"
    t.string "pi_command_project_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "prompt_mode"
    t.string "builder_status"
    t.json "input_payload", default: {}, null: false
    t.json "logs", default: [], null: false
    t.text "output_text"
    t.datetime "started_at"
    t.datetime "finished_at"
    t.index ["build_card_id"], name: "index_crowdbylt_build_runs_on_build_card_id"
    t.index ["builder_status"], name: "index_crowdbylt_build_runs_on_builder_status"
    t.index ["pi_command_project_id"], name: "index_crowdbylt_build_runs_on_pi_command_project_id"
    t.index ["pi_command_ticket_id"], name: "index_crowdbylt_build_runs_on_pi_command_ticket_id"
    t.index ["prompt_mode"], name: "index_crowdbylt_build_runs_on_prompt_mode"
    t.index ["status"], name: "index_crowdbylt_build_runs_on_status"
  end

  create_table "crowdbylt_callback_events", force: :cascade do |t|
    t.integer "build_run_id", null: false
    t.string "state", null: false
    t.json "payload", default: {}, null: false
    t.text "summary"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["build_run_id"], name: "index_crowdbylt_callback_events_on_build_run_id"
    t.index ["state"], name: "index_crowdbylt_callback_events_on_state"
  end

  create_table "crowdbylt_pre_build_votes", force: :cascade do |t|
    t.integer "build_card_id", null: false
    t.string "user_gid", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["build_card_id", "user_gid"], name: "idx_crowdbylt_pre_votes_unique_user", unique: true
    t.index ["build_card_id"], name: "index_crowdbylt_pre_build_votes_on_build_card_id"
  end

  create_table "crowdbylt_preview_containers", force: :cascade do |t|
    t.integer "build_card_id", null: false
    t.integer "build_run_id"
    t.string "container_name", null: false
    t.string "status", default: "created", null: false
    t.string "url"
    t.json "metadata", default: {}, null: false
    t.datetime "started_at"
    t.datetime "stopped_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["build_card_id"], name: "index_crowdbylt_preview_containers_on_build_card_id"
    t.index ["build_run_id"], name: "index_crowdbylt_preview_containers_on_build_run_id"
    t.index ["container_name"], name: "index_crowdbylt_preview_containers_on_container_name", unique: true
    t.index ["status"], name: "index_crowdbylt_preview_containers_on_status"
  end

  create_table "crowdbylt_release_candidates", force: :cascade do |t|
    t.integer "build_card_id", null: false
    t.string "status", default: "ready", null: false
    t.json "source_commits", default: {}, null: false
    t.datetime "accepted_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["build_card_id"], name: "index_crowdbylt_release_candidates_on_build_card_id"
    t.index ["status"], name: "index_crowdbylt_release_candidates_on_status"
  end

  create_table "crowdbylt_result_votes", force: :cascade do |t|
    t.integer "build_run_id", null: false
    t.string "user_gid", null: false
    t.string "vote", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["build_run_id", "user_gid"], name: "idx_crowdbylt_result_votes_unique_user", unique: true
    t.index ["build_run_id"], name: "index_crowdbylt_result_votes_on_build_run_id"
    t.index ["vote"], name: "index_crowdbylt_result_votes_on_vote"
  end

  create_table "crowdbylt_status_events", force: :cascade do |t|
    t.integer "build_card_id", null: false
    t.integer "build_run_id"
    t.string "from_status"
    t.string "to_status", null: false
    t.text "event_detail"
    t.boolean "callback_required", default: false, null: false
    t.datetime "callback_attempted_at"
    t.string "callback_status"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["build_card_id"], name: "index_crowdbylt_status_events_on_build_card_id"
    t.index ["build_run_id"], name: "index_crowdbylt_status_events_on_build_run_id"
    t.index ["to_status"], name: "index_crowdbylt_status_events_on_to_status"
  end

  add_foreign_key "crowdbylt_agent_runs", "crowdbylt_build_cards", column: "build_card_id"
  add_foreign_key "crowdbylt_agent_runs", "crowdbylt_build_runs", column: "build_run_id"
  add_foreign_key "crowdbylt_build_runs", "crowdbylt_build_cards", column: "build_card_id"
  add_foreign_key "crowdbylt_callback_events", "crowdbylt_build_runs", column: "build_run_id"
  add_foreign_key "crowdbylt_pre_build_votes", "crowdbylt_build_cards", column: "build_card_id"
  add_foreign_key "crowdbylt_preview_containers", "crowdbylt_build_cards", column: "build_card_id"
  add_foreign_key "crowdbylt_preview_containers", "crowdbylt_build_runs", column: "build_run_id"
  add_foreign_key "crowdbylt_release_candidates", "crowdbylt_build_cards", column: "build_card_id"
  add_foreign_key "crowdbylt_result_votes", "crowdbylt_build_runs", column: "build_run_id"
  add_foreign_key "crowdbylt_status_events", "crowdbylt_build_cards", column: "build_card_id"
  add_foreign_key "crowdbylt_status_events", "crowdbylt_build_runs", column: "build_run_id"
end
