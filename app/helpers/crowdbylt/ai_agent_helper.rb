module Crowdbylt
  module AiAgentHelper
    def crowdbylt_ai_agent_icon
      ping_url = crowdbylt_ai_agent_ping_url

      icon_div = content_tag(:div, class: "crowdbylt-ai-agent-icon", id: "crowdbylt-ai-agent-trigger") do
        content_tag(:svg, class: "crowdbylt-ai-agent-icon-svg", viewBox: "0 0 24 24", xmlns: "http://www.w3.org/2000/svg") do
          safe_join([
            content_tag(:path, nil, d: "M21 11.5a8.4 8.4 0 0 1-.9 3.8 8.5 8.5 0 0 1-7.6 4.7 8.4 8.4 0 0 1-3.8-.9L3 21l1.9-5.7a8.4 8.4 0 0 1-.9-3.8 8.5 8.5 0 0 1 4.7-7.6A8.4 8.4 0 0 1 12.5 3h.5A8 8 0 0 1 21 11v.5Z"),
            content_tag(:path, nil, d: "M9 10.5h6M9 14h4.25")
          ])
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
