module Crowdbylt
  module Workflow
    class AgentResponseParser
      def self.call(text)
        new(text).call
      end

      def initialize(text)
        @text = text.to_s
      end

      def call
        json_response = parse_json_response
        return json_response if json_response.present?

        {
          approved: approved,
          summary: value_for("summary"),
          feedback: value_for("feedback")
        }.compact
      end

      private

      attr_reader :text

      def parse_json_response
        json_candidate = text[/```json\s*(.*?)\s*```/m, 1] || text[/(\{.*\})/m, 1]
        return unless json_candidate

        parsed = JSON.parse(json_candidate)
        {
          approved: boolean_value(parsed["approved"]),
          summary: parsed["summary"].to_s.presence,
          feedback: parsed["feedback"].to_s.presence
        }.compact
      rescue JSON::ParserError
        nil
      end

      def approved
        match = text.match(/approved:\s*(true|false)/i)
        return unless match

        match[1].casecmp("true").zero?
      end

      def boolean_value(value)
        return true if value == true || value.to_s.downcase == "true"
        return false if value == false || value.to_s.downcase == "false"
      end

      def value_for(name)
        match = text.match(/^#{Regexp.escape(name)}:\s*(.+)$/i)
        match && match[1].strip.presence
      end
    end
  end
end
