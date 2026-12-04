# frozen_string_literal: true

ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rspec/rails"
require "capybara/cuprite"
require "view_component/test_helpers"
require "capybara/rspec"

Rails.root.glob("spec/support/**/*.rb").each { |file| require file }

# CI runners can be slow to start Chrome.
CUPRITE_OPTIONS = { window_size: [1200, 800], js_errors: true, timeout: 10, process_timeout: 30,
                    inspector: ENV.fetch("INSPECTOR", nil) }.freeze
Capybara.register_driver(:cuprite) { |app| Capybara::Cuprite::Driver.new(app, **CUPRITE_OPTIONS) }

RSpec.configure do |config|
  config.expect_with(:rspec) { |c| c.include_chain_clauses_in_custom_matcher_descriptions = true }
  config.mock_with(:rspec) { |m| m.verify_partial_doubles = true }
  config.shared_context_metadata_behavior = :apply_to_host_groups
  config.disable_monkey_patching!
  config.order = :random
  Kernel.srand config.seed

  config.infer_spec_type_from_file_location!
  config.filter_rails_from_backtrace!

  config.before(:each, type: :system) { driven_by :cuprite, options: CUPRITE_OPTIONS.dup }
  config.define_derived_metadata(file_path: %r{/spec/build/}) { |metadata| metadata[:type] = :feature }

  config.include ViewComponent::TestHelpers, type: :component
  config.include Capybara::RSpecMatchers, type: :component
end
