module Crowdbylt
  class MissingConfigurationError < StandardError; end

  class Configuration
    attr_accessor :project_name,
                  :project_url,
                  :mount_path,
                  :callback_secret,
                  :builder_prompt_settings,
                  :pi_coding_base_url,
                  :pi_coding_api_key,
                  :pi_coding_timeout,
                  :pi_coding_client,
                  :ai_chat_url,
                  :pi_coding_host_workspace_root,
                  :pi_coding_container_workspace_root,
                  :worktree_root,
                  :source_repositories,
                  :preview_command,
                  :preview_container_image,
                  :environment_file_path,
                  :symb_path

    def initialize
      @project_name = "CrowdBylt"
      @project_url = nil
      @mount_path = "/crowdbylt"
      @callback_secret = nil
      @builder_prompt_settings = {}
      @pi_coding_base_url = nil
      @pi_coding_api_key = nil
      @pi_coding_timeout = 600
      @pi_coding_client = nil
      @ai_chat_url = "http://127.0.0.1:7681/"
      @pi_coding_host_workspace_root = nil
      @pi_coding_container_workspace_root = nil
      @worktree_root = nil
      @source_repositories = nil
      @preview_command = nil
      @preview_container_image = nil
      @environment_file_path = nil
      @symb_path = nil
      @current_user_resolver = nil
      @admin_predicate = nil
      @category_options_provider = nil
    end

    def current_user(&block)
      @current_user_resolver = block if block
      @current_user_resolver
    end

    def admin(&block)
      @admin_predicate = block if block
      @admin_predicate
    end

    def category_options(&block)
      @category_options_provider = block if block
      @category_options_provider
    end

    def category_options_for(controller = nil)
      return default_category_options unless @category_options_provider

      if controller
        Array(controller.instance_exec(&@category_options_provider))
      else
        Array(@category_options_provider.call)
      end
    end

    def current_user_for(controller)
      unless @current_user_resolver
        raise MissingConfigurationError,
              "CrowdBylt current-user integration is not configured. Set config.current_user { current_user } in config/initializers/crowdbylt.rb."
      end

      controller.instance_exec(&@current_user_resolver)
    end

    def admin_for?(controller, user = nil)
      return false unless @admin_predicate

      if @admin_predicate.arity == 2
        controller.instance_exec(user, self, &@admin_predicate)
      elsif @admin_predicate.arity == 1
        controller.instance_exec(user, &@admin_predicate)
      else
        controller.instance_exec(&@admin_predicate)
      end
    end

    def validate_required!
      current_user_for(ConfigurationValidationContext.new)
      true
    end

    def required_host_setting_status
      {
        pi_coding_base_url: pi_coding_base_url.presence,
        worktree_root: resolved_worktree_root.present?
      }
    end

    def required_host_settings_configured?
      missing_required_host_settings.empty?
    end

    def missing_required_host_settings
      required_host_setting_status.select { |_name, value| value.blank? }.keys
    end

    def resolved_worktree_root
      worktree_root.presence || Rails.root.join("storage", "crowdbylt", "worktrees").to_s
    end

    def resolved_source_repositories
      configured = source_repositories.presence
      return configured if configured

      {
        "website-builder" => Rails.root.to_s,
        "crowdbylt" => Crowdbylt::Engine.root.to_s
      }
    end

    private

    def default_category_options
      [
        "New app idea",
        "New feature",
        "Bug fix",
        "UI improvement",
        "Workflow change",
        "Plugin",
        "Small automation",
        "Larger product direction"
      ]
    end

    class ConfigurationValidationContext
      def current_user
        nil
      end
    end
  end
end
