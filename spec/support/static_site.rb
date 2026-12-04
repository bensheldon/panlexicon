# frozen_string_literal: true

# Serves the Parklife output in ./build the way GitHub Pages does:
# `/` and `/words/artifice/` are their directory's index.html.
class StaticSite
  def initialize(root)
    @root = Pathname.new(root)
  end

  def call(env)
    path = Rack::Utils.unescape_path(env["PATH_INFO"]).delete_prefix("/")
    file = [@root.join(path), @root.join(path, "index.html")].find(&:file?)
    return [404, { "content-type" => "text/html" }, [@root.join("404.html").read]] unless file

    [200, { "content-type" => Rack::Mime.mime_type(file.extname, "text/html") }, [file.binread]]
  end
end

RSpec.configure do |config|
  # Specs tagged :build run against ./build, and only with `--tag build`.
  config.filter_run_excluding :build unless config.inclusion_filter[:build]

  config.around(:each, :build) do |example|
    build_dir = Rails.root.join("build")
    raise "No build; run bin/parklife build first" unless build_dir.join("index.html").exist?

    original_app = Capybara.app
    Capybara.app = StaticSite.new(build_dir)
    Capybara.current_driver = :cuprite
    example.run
  ensure
    Capybara.reset_sessions!
    Capybara.use_default_driver
    Capybara.app = original_app
  end
end
