crowdbylt_environment_file = Crowdbylt::EnvironmentFile.default_path
Crowdbylt::EnvironmentFile.load!(crowdbylt_environment_file)

Crowdbylt.configure do |config|
  config.project_name = "Dummy"
  config.project_url = ""
  config.mount_path = "/crowdbylt"
  config.callback_secret = ENV["CROWDBYLT_CALLBACK_SECRET"]
  config.builder_prompt_settings = {}

  # In-house pi-coding integration.
  config.pi_coding_base_url = ENV["CROWDBYLT_PI_CODING_BASE_URL"]
  config.pi_coding_api_key = ENV["CROWDBYLT_PI_CODING_API_KEY"]
  config.ai_chat_url = ENV["CROWDBYLT_AI_CHAT_URL"].presence || "http://127.0.0.1:7681/"
  config.worktree_root = ENV["CROWDBYLT_WORKTREE_ROOT"]
  config.preview_command = ENV["CROWDBYLT_PREVIEW_COMMAND"]
  config.preview_container_image = ENV["CROWDBYLT_PREVIEW_CONTAINER_IMAGE"]
  config.environment_file_path = crowdbylt_environment_file
  config.symb_path = "./symb"

  config.current_user { current_user }
  config.admin { |user| user.respond_to?(:admin?) && user.admin? }

  # Optional category labels for the card submission form.
  # config.category_options do
  #   ["New feature", "Bug fix", "UI improvement"]
  # end
end
