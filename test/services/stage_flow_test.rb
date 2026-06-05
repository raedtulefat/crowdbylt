require "test_helper"

module Crowdbylt
  class StageFlowTest < ActiveSupport::TestCase
    setup do
      @submitted_runs = []
      Crowdbylt.configuration.pi_command_submitter = lambda do |build_run|
        @submitted_runs << build_run
        { "ticket_id" => "pi-ticket-#{build_run.id}", "status" => "received" }
      end
    end

    teardown do
      load Rails.root.join("config/initializers/crowdbylt.rb")
    end

    test "move card resets advances and reverses through stages" do
      card = create_card(status: "submitted")

      assert_equal "received", StageFlow.move_card(card.id, 1).status
      assert_equal "submitted", StageFlow.move_card(card.id, -1).status
      assert_equal "received", StageFlow.move_card(card.id, [1]).status
      assert_equal "submitted", StageFlow.move_card(card.id, 0).status
    end

    test "placeholder votes advance the voting card after ten votes" do
      card = create_card(status: "voting")
      flow = StageFlow.new

      9.times { flow.perform_action(card.id, "vote") }
      assert_equal "voting", card.reload.status
      assert_equal 9, StageFlow.vote_count(card)

      flow.perform_action(card.id, "vote")
      assert_equal "staging", card.reload.status
      assert_equal 10, StageFlow.vote_count(card)
    end

    test "byld it creates one build run and submits it to the external builder" do
      card = create_card(status: "submitted")

      result = StageFlow.new.perform_action(card.id, "advance")
      run = card.build_runs.order(:id).last

      assert_equal "received", result.status
      assert_equal "received", card.reload.status
      assert_equal "received", run.status
      assert_equal [run], @submitted_runs
      assert_includes run.prompt_text, "CrowdBylt build request"
    end

    test "byld it retries the same queued build run without creating duplicates" do
      card = create_card(status: "submitted")
      run = card.build_runs.create!(status: "queued")
      card.update!(status: "submitted")

      StageFlow.new.perform_action(card.id, "advance")

      assert_equal 1, card.build_runs.count
      assert_equal [run], @submitted_runs
      assert_equal "received", run.reload.status
    end

    test "byld it records failed build state when external builder submission fails" do
      Crowdbylt.configuration.pi_command_submitter = lambda do |_build_run|
        raise PiCommandBuildSubmitter::SubmissionError, "Builder is unavailable"
      end
      card = create_card(status: "submitted")

      StageFlow.new.perform_action(card.id, "advance")
      run = card.build_runs.order(:id).last

      assert_equal "failed", card.reload.status
      assert_equal "failed", run.status
      assert_equal "Builder is unavailable", run.failure_message
    end

    test "failed cards use terminal display stage without changing normal progression" do
      failed = create_card(status: "failed")
      stage = StageFlow.stage_for(failed)

      assert_equal "Failed", stage.label
      assert_equal "none", stage.action_kind

      deploying = create_card(status: "deploying")
      assert_equal "shipped", StageFlow.move_card(deploying.id, 1).status
    end

    private

    def create_card(status:)
      BuildCard.create!(
        title: "Office pathing request",
        description: "Make office agents route around desks.",
        category: "Game mechanics",
        status: status,
        submitter_gid: "test/User/1"
      )
    end
  end
end
