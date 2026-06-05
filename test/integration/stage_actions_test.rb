require "test_helper"

module Crowdbylt
  class StageActionsTest < ActionDispatch::IntegrationTest
    User = Struct.new(:id)

    setup do
      Crowdbylt.configure do |config|
        config.current_user { User.new(1) }
        config.admin { false }
        config.pi_command_submitter = lambda do |build_run|
          { "ticket_id" => "pi-ticket-#{build_run.id}", "status" => "received" }
        end
        config.pi_command_decision_submitter = nil
      end
    end

    teardown do
      load Rails.root.join("config/initializers/crowdbylt.rb")
    end

    test "stage action advances card using engine route" do
      card = BuildCard.create!(
        title: "Office pathing request",
        description: "Make office agents route around desks.",
        category: "Game mechanics",
        status: "submitted",
        submitter_gid: "test/User/1"
      )

      post "/crowdbylt/cards/#{card.id}/stage_action", params: { stage_action: "advance" }

      assert_redirected_to "/crowdbylt/cards/#{card.id}"
      assert_equal "received", card.reload.status
      assert_equal "received", card.build_runs.last.status
      assert_equal "pi-ticket-#{card.build_runs.last.id}", card.build_runs.last.pi_command_ticket_id
    end

    test "stage action accept submits PiCommand decision before accepting tracked staged card" do
      submitted = []
      Crowdbylt.configuration.pi_command_decision_submitter = lambda do |build_run, decision, summary|
        submitted << [build_run.pi_command_ticket_id, decision, summary]
        { "status" => "accepted" }
      end
      card = BuildCard.create!(
        title: "Staged tracked request",
        description: "Accept through the shared stage flow.",
        category: "Game mechanics",
        status: "staging",
        submitter_gid: "test/User/1"
      )
      card.build_runs.create!(
        status: "staging_ready",
        pi_command_ticket_id: "pi-ticket-staged",
        pi_command_project_id: "demo-app"
      )

      post "/crowdbylt/cards/#{card.id}/stage_action", params: { stage_action: "advance" }

      assert_redirected_to "/crowdbylt/cards/#{card.id}"
      assert_equal "accepted", card.reload.status
      assert_equal [["pi-ticket-staged", "accepted", "CrowdBylt accepted this staged build."]], submitted
    end

    test "stage action accept does not advance when PiCommand decision is unfinished" do
      Crowdbylt.configuration.pi_command_decision_submitter = lambda do |_build_run, _decision, _summary|
        { "status" => "building" }
      end
      card = BuildCard.create!(
        title: "Unfinished tracked request",
        description: "Do not accept until PiCommand finishes.",
        category: "Game mechanics",
        status: "staging",
        submitter_gid: "test/User/1"
      )
      card.build_runs.create!(
        status: "staging_ready",
        pi_command_ticket_id: "pi-ticket-unfinished",
        pi_command_project_id: "demo-app"
      )

      post "/crowdbylt/cards/#{card.id}/stage_action", params: { stage_action: "advance" }

      assert_redirected_to "/crowdbylt/cards/#{card.id}"
      assert_equal "staging", card.reload.status
      assert_equal "PiCommand returned building for this decision.", flash[:alert]
    end
  end
end
