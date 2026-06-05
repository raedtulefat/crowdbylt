module Crowdbylt
  class Engine < ::Rails::Engine
    isolate_namespace Crowdbylt

    initializer "crowdbylt.assets.precompile" do |app|
      app.config.assets.precompile += %w[crowdbylt/application.css]
    end

    initializer "crowdbylt.console_helpers" do |app|
      app.console do
        TOPLEVEL_BINDING.receiver.define_singleton_method(:move_card) do |id, direction|
          Crowdbylt::StageFlow.move_card(id, direction)
        end
      end
    end
  end
end
