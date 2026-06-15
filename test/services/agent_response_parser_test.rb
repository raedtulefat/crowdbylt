require "test_helper"

module Crowdbylt
  module Workflow
    class AgentResponseParserTest < ActiveSupport::TestCase
      test "parses key value response block" do
        parsed = AgentResponseParser.call("approved: true\nsummary: Looks good\nfeedback:")

        assert_equal true, parsed[:approved]
        assert_equal "Looks good", parsed[:summary]
        assert_nil parsed[:feedback]
      end

      test "parses fenced json response block" do
        parsed = AgentResponseParser.call(<<~TEXT)
          The plan is ready.

          ```json
          {
            "approved": true,
            "summary": "The plan is sound.",
            "feedback": null
          }
          ```
        TEXT

        assert_equal true, parsed[:approved]
        assert_equal "The plan is sound.", parsed[:summary]
        assert_nil parsed[:feedback]
      end
    end
  end
end
