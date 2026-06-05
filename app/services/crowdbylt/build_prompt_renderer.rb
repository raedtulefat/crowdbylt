module Crowdbylt
  class BuildPromptRenderer
    def initialize(build_run, configuration: Crowdbylt.configuration)
      @build_run = build_run
      @build_card = build_run.build_card
      @configuration = configuration
    end

    def render
      <<~PROMPT
        CrowdBylt build request

        Project:
        - Name: #{configuration.project_name}
        - URL: #{project_url}
        - CrowdBylt mount path: #{mount_path}

        Card:
        - ID: #{build_card.id}
        - Title: #{build_card.title}
        - Category: #{build_card.category.presence || "Uncategorized"}
        - Status: #{build_card.status}

        Description:
        #{build_card.description}

        Build run:
        - ID: #{build_run.id}
        - Status: #{build_run.status}

        Callback contract:
        - Endpoint: POST #{callback_endpoint}
        - Header: X-CrowdBylt-Callback-Secret
        - Read the callback secret from the host environment. Do not print, log, commit, or expose the secret.
        - Status values: received, planning, reviewing_plan, building, reviewing_changes, under_review, staging_ready, failed.
        - Send under_review with staging_url when a preview is deployed and ready for user review.
        - Send failure_message and summary when the build fails.

        Expected output:
        - Implement the requested software change in an isolated workspace or branch.
        - Run relevant checks and summarize what passed or failed.
        - Deploy or expose a staging preview when possible.
        - Call back asynchronously with build status updates and the staging URL.
      PROMPT
    end

    private

    attr_reader :build_run, :build_card, :configuration

    def project_url
      configuration.project_url.presence || "HOST_PROJECT_URL"
    end

    def mount_path
      configuration.mount_path.presence || "/crowdbylt"
    end

    def callback_endpoint
      "#{project_url}#{mount_path}/callbacks/build_runs/#{build_run.id}"
    end
  end
end
