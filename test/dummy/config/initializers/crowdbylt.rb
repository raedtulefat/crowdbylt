Crowdbylt.configure do |config|
  config.project_name = "Dummy CrowdBylt Host"
  config.project_url = "http://www.example.com"
  config.mount_path = "/crowdbylt"
  config.callback_secret = "dummy-callback-value"
  config.builder_prompt_settings = { "runner" => "dummy" }
  config.current_user { nil }
  config.admin { false }
end
