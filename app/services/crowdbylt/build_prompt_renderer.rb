module Crowdbylt
  class BuildPromptRenderer
    def initialize(build_run, configuration: Crowdbylt.configuration)
      @build_run = build_run
      @build_card = build_run.build_card
      @configuration = configuration
    end

    def render
      Workflow::PromptBuilder.new.build_prompt(
        build_card,
        prompt_mode: build_run.prompt_mode.presence || "BUILD",
        workspace_root: workspace_root
      )
    end

    private

    attr_reader :build_run, :build_card, :configuration

    def workspace_root
      build_card.git_state.presence&.fetch("root", nil) || configuration.resolved_worktree_root
    end
  end
end
