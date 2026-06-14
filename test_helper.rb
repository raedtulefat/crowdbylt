require_relative 'config/environment'

class TestHelper
  include ActionView::Helpers::TagHelper
  include ActionView::Helpers::TextHelper
  include Crowdbylt::AiAgentHelper
end

helper = TestHelper.new
puts helper.crowdbylt_ai_agent_icon
