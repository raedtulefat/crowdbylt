require "crowdbylt/version"
require "crowdbylt/configuration"
require "crowdbylt/environment_file"
require "crowdbylt/engine"

module Crowdbylt
  class << self
    def configuration
      @configuration ||= Configuration.new
    end

    def configure
      yield configuration
    end

    def reset_configuration!
      @configuration = Configuration.new
    end
  end
end
