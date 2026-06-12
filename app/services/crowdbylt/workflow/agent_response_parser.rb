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
        {
          approved: approved,
          summary: value_for("summary"),
          feedback: value_for("feedback")
        }.compact
      end

      private

      attr_reader :text

      def approved
        match = text.match(/approved:\s*(true|false)/i)
        return unless match

        match[1].casecmp("true").zero?
      end

      def value_for(name)
        match = text.match(/^#{Regexp.escape(name)}:\s*(.+)$/i)
        match && match[1].strip.presence
      end
    end
  end
end
