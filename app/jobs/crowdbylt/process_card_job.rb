module Crowdbylt
  class ProcessCardJob < ApplicationJob
    queue_as :default

    def perform(build_card_id)
      Workflow::Processor.new.process(build_card_id)
    end
  end
end
