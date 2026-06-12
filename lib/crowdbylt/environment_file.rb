require "active_support/core_ext/object/blank"
require "pathname"

module Crowdbylt
  class EnvironmentFile
    ALLOWED_KEYS = %w[
      CROWDBYLT_PROJECT_URL
      CROWDBYLT_CALLBACK_SECRET
      CROWDBYLT_PI_CODING_BASE_URL
      CROWDBYLT_PI_CODING_API_KEY
      CROWDBYLT_WORKTREE_ROOT
      CROWDBYLT_PREVIEW_COMMAND
      CROWDBYLT_PREVIEW_CONTAINER_IMAGE
    ].freeze

    def self.default_path
      Rails.root.join("storage", "crowdbylt.env")
    end

    def self.load!(path = default_path)
      new(path).load!
    end

    def initialize(path)
      @path = Pathname(path)
    end

    def load!
      return {} unless path.exist?

      loaded_values = {}

      path.read.lines.each do |line|
        key, raw_value = parse_line(line)
        next unless key
        next unless ENV[key].blank?

        value = parse_value(raw_value)
        ENV[key] = value
        loaded_values[key] = value
      end

      loaded_values
    end

    def update!(key, value)
      key = key.to_s
      value = value.to_s.strip

      raise ArgumentError, "Unsupported setting." unless ALLOWED_KEYS.include?(key)
      raise ArgumentError, "#{key} cannot be blank." if value.blank?

      path.dirname.mkpath
      lines = path.exist? ? path.read.lines : []
      escaped_line = "#{key}=#{escape_value(value)}\n"
      replaced = false

      updated_lines = lines.map do |line|
        if line.match?(/\A\s*#{Regexp.escape(key)}\s*=/)
          replaced = true
          escaped_line
        else
          line
        end
      end

      updated_lines << "\n" if updated_lines.any? && updated_lines.last.strip.present? && !replaced
      updated_lines << escaped_line unless replaced
      path.write(updated_lines.join)
      ENV[key] = value
      value
    end

    private

    attr_reader :path

    def parse_line(line)
      match = line.match(/\A\s*([A-Z0-9_]+)\s*=\s*(.*?)\s*\z/)
      return unless match

      key = match[1]
      return unless ALLOWED_KEYS.include?(key)

      [key, match[2]]
    end

    def parse_value(value)
      value = value.to_s.strip
      return value.undump if value.start_with?('"')
      return value[1...-1] if value.start_with?("'") && value.end_with?("'")

      value
    rescue ArgumentError
      value
    end

    def escape_value(value)
      return value if value.match?(/\A[A-Za-z0-9_:@.\/\-=]+\z/)

      value.inspect
    end
  end
end
