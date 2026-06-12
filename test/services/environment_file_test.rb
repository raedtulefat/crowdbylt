require "test_helper"

class EnvironmentFileTest < ActiveSupport::TestCase
  ENV_KEYS = Crowdbylt::EnvironmentFile::ALLOWED_KEYS + ["UNSUPPORTED_CROWDBYLT_KEY"]

  setup do
    @original_values = ENV_KEYS.to_h { |key| [key, ENV[key]] }
    ENV_KEYS.each { |key| ENV.delete(key) }
    @path = Rails.root.join("tmp", "crowdbylt-environment-file-test.env")
    FileUtils.rm_f(@path)
  end

  teardown do
    ENV_KEYS.each { |key| ENV.delete(key) }
    @original_values.each { |key, value| ENV[key] = value if value }
    FileUtils.rm_f(@path)
  end

  test "default path uses writable Rails storage" do
    assert_equal Rails.root.join("storage", "crowdbylt.env"), Crowdbylt::EnvironmentFile.default_path
  end

  test "loads allowed values from saved environment file" do
    @path.write(<<~ENV_FILE)
      CROWDBYLT_PI_CODING_BASE_URL=https://pi.example.test:8788
      CROWDBYLT_CALLBACK_SECRET="secret with spaces"
      UNSUPPORTED_CROWDBYLT_KEY=ignored
    ENV_FILE

    loaded_values = Crowdbylt::EnvironmentFile.load!(@path)

    assert_equal "https://pi.example.test:8788", ENV["CROWDBYLT_PI_CODING_BASE_URL"]
    assert_equal "secret with spaces", ENV["CROWDBYLT_CALLBACK_SECRET"]
    assert_nil ENV["UNSUPPORTED_CROWDBYLT_KEY"]
    assert_equal(
      {
        "CROWDBYLT_PI_CODING_BASE_URL" => "https://pi.example.test:8788",
        "CROWDBYLT_CALLBACK_SECRET" => "secret with spaces"
      },
      loaded_values
    )
  end

  test "deployment environment values take precedence over saved file values" do
    ENV["CROWDBYLT_PI_CODING_BASE_URL"] = "https://deployed.example.test:8788"
    @path.write("CROWDBYLT_PI_CODING_BASE_URL=https://saved.example.test:8788\n")

    loaded_values = Crowdbylt::EnvironmentFile.load!(@path)

    assert_equal "https://deployed.example.test:8788", ENV["CROWDBYLT_PI_CODING_BASE_URL"]
    assert_empty loaded_values
  end

  test "updated values can be loaded after process restart" do
    Crowdbylt::EnvironmentFile.new(@path).update!("CROWDBYLT_PI_CODING_API_KEY", "secret with spaces")
    ENV.delete("CROWDBYLT_PI_CODING_API_KEY")

    Crowdbylt::EnvironmentFile.load!(@path)

    assert_equal "secret with spaces", ENV["CROWDBYLT_PI_CODING_API_KEY"]
  end
end
