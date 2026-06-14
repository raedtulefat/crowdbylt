module Crowdbylt
  module Generators
    class InstallGenerator < Rails::Generators::Base
      source_root File.expand_path("templates", __dir__)

      class_option :project_name,
                   type: :string,
                   desc: "Human-readable project name shown in CrowdBylt."
      class_option :project_url,
                   type: :string,
                   desc: "Public URL for the host project."
      class_option :mount_path,
                   type: :string,
                   default: "/crowdbylt",
                   desc: "Path where the CrowdBylt engine should be mounted."
      class_option :callback_secret_env,
                   type: :string,
                   default: "CROWDBYLT_CALLBACK_SECRET",
                   desc: "Environment variable that stores the builder callback secret."
      class_option :current_user_method,
                   type: :string,
                   default: "current_user",
                   desc: "Controller method that resolves the authenticated host user."
      class_option :admin_predicate,
                   type: :string,
                   default: "user.respond_to?(:admin?) && user.admin?",
                   desc: "Ruby expression used to decide whether the resolved user is an admin."
      class_option :skip_current_user_check,
                   type: :boolean,
                   default: false,
                   desc: "Install even when the current-user method is not present yet."
      class_option :symb_path,
                   type: :string,
                   desc: "Path to the symb directory for discovery."

      def validate_host_application
        return if defined?(Rails.root) && Rails.root

        raise Thor::Error, "CrowdBylt installer must run inside a Rails application."
      end

      def validate_current_user_integration
        return if options[:skip_current_user_check]
        return if controller_exposes?(current_user_method)

        raise Thor::Error, <<~MESSAGE.strip
          CrowdBylt needs a host current-user integration before installation can continue.
          Define `#{current_user_method}` on ApplicationController, pass --current-user-method=METHOD,
          or rerun with --skip-current-user-check and edit the generated initializer before enabling user actions.
        MESSAGE
      end

      def print_dependency_instructions
        return if gemfile_contains_crowdbylt?

        say "Add CrowdBylt to the host Gemfile before bundling:", :yellow
        say '  gem "crowdbylt", git: "https://github.com/raedtulefat/crowdbylt.git", branch: "main"', :yellow
      end

      def copy_initializer
        template "crowdbylt.rb.tt", "config/initializers/crowdbylt.rb"
      end

      def install_migrations
        migration_files = Dir[engine_migrations_path.join("*.rb")]

        if migration_files.empty?
          say "No CrowdBylt migrations to copy yet.", :green
        else
          migration_files.each do |migration_file|
            copy_file migration_file, File.join("db/migrate", File.basename(migration_file))
          end
        end
      end

      def add_mount_route
        route %(mount Crowdbylt::Engine => "#{mount_path}", as: :crowdbylt)
      end

      def print_next_steps
        say "CrowdBylt installer finished.", :green
        say "Review config/initializers/crowdbylt.rb and run bundle install if the gem dependency was just added.", :green
        if discovered_symb_path
          say "Symb path discovered: #{discovered_symb_path}", :yellow
          say "Symb bridge default configured: #{symb_bridge_url}", :yellow
        end
      end

      private

      def discovered_symb_path
        @discovered_symb_path ||= options[:symb_path] || find_symb_in_project
      end

      def find_symb_in_project
        search_paths = [Rails.root, Rails.root.parent] rescue [Pathname.new(Dir.pwd), Pathname.new(Dir.pwd).parent]
        search_paths.each do |path|
          full_path = Pathname.new(path).join("symb")
          return full_path.to_s if full_path.directory? && full_path.join("symb.sh").file?
        end
        nil
      end

      def symb_bridge_url
        discovered_symb_path ? "http://127.0.0.1:8788" : nil
      end

      def controller_exposes?(method_name)
        return false unless defined?(::ApplicationController)

        controller = ::ApplicationController
        controller.method_defined?(method_name) || controller.private_method_defined?(method_name)
      end

      def gemfile_contains_crowdbylt?
        gemfile = Rails.root.join("Gemfile")
        gemfile.exist? && gemfile.read.include?('gem "crowdbylt"')
      end

      def engine_migrations_path
        Crowdbylt::Engine.root.join("db/migrate")
      end

      def project_name
        options[:project_name].presence || Rails.application.class.module_parent_name
      end

      def project_url
        options[:project_url].to_s
      end

      def mount_path
        options[:mount_path].presence || "/crowdbylt"
      end

      def callback_secret_env
        options[:callback_secret_env].presence || "CROWDBYLT_CALLBACK_SECRET"
      end

      def current_user_method
        options[:current_user_method].presence || "current_user"
      end

      def admin_predicate
        options[:admin_predicate].presence || "false"
      end
    end
  end
end
