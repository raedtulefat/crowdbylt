require_relative "lib/crowdbylt/version"

Gem::Specification.new do |spec|
  spec.name        = "crowdbylt"
  spec.version     = Crowdbylt::VERSION
  spec.authors     = ["CrowdBylt contributors"]
  spec.homepage    = "https://github.com/raedtulefat/crowdbylt"
  spec.summary     = "Community-driven software building Rails engine."
  spec.description = "CrowdBylt provides a mountable Rails engine for community-driven request intake, voting, and build workflows."
  spec.license     = "MIT"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = spec.homepage
  spec.metadata["changelog_uri"] = "#{spec.homepage}/releases"

  spec.files = Dir.chdir(File.expand_path(__dir__)) do
    Dir["{app,config,db,lib}/**/*", "MIT-LICENSE", "Rakefile", "README.md"]
  end

  spec.add_dependency "rails", ">= 7.1.5.1", "< 8.1"
end
