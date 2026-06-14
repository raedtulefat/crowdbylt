module Crowdbylt
  module AiAgentHelper
    def crowdbylt_ai_agent_icon
      ping_url = crowdbylt_ai_agent_ping_url

      icon_div = content_tag(:div, class: "crowdbylt-ai-agent-icon", id: "crowdbylt-ai-agent-trigger") do
        content_tag(:svg, class: "crowdbylt-ai-agent-icon-svg", viewBox: "0 0 24 24", xmlns: "http://www.w3.org/2000/svg") do
          content_tag(:path, nil, d: "M12 2a2 2 0 0 1 2 2v2a2 2 0 0 1-2 2 2 2 0 0 1-2-2V4a2 2 0 0 1 2-2zm7 3h-1.38a5 5 0 0 0-4.86-4.32A2 2 0 0 0 11 5v2H7a2 2 0 0 0-2 2v10a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2V7a2 2 0 0 0-2-2zm-2 13H7v-2h8v2zm0-4H7v-2h8v2zm0-4H7V9h8v2z")
        end
      end
      tooltip_div = content_tag(:div, class: "crowdbylt-ai-agent-tooltip", id: "crowdbylt-ai-agent-tooltip") do
        content_tag(:span, "I'm here and ready...", class: "crowdbylt-ai-agent-message")
      end
      content_tag(:div, class: "crowdbylt-ai-agent", id: "crowdbylt-ai-agent-container", data: { ping_url: ping_url }) do
        icon_div.html_safe + tooltip_div.html_safe
      end
    end

    private

    def crowdbylt_ai_agent_ping_url
      crowdbylt.ai_agent_ping_path
    rescue NoMethodError
      ai_agent_ping_path
    rescue NoMethodError
      nil
    end
  end
end
