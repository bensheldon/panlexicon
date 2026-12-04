# frozen_string_literal: true

# Builds the Vite assets once before the tests (when they've changed),
# instead of autoBuild on the first request, which can time out a browser
# test. https://mattbrictson.com/blog/faster-vite-test-without-autobuild
RSpec.configure do |config|
  config.before(:suite) do
    File.open(Rails.root.join("tmp/vite-build.lock"), File::RDWR | File::CREAT) do |lock|
      lock.flock(File::LOCK_EX)
      ViteRuby.commands.build || raise("Vite build failed")
    end
  end
end
