# frozen_string_literal: true

require_relative "boot"

require "rails"
require "active_model/railtie"
require "action_controller/railtie"
require "action_view/railtie"

Bundler.require(*Rails.groups)

module Panlexicon
  class Application < Rails::Application
    config.load_defaults 8.1
    config.autoload_lib(ignore: %w[tasks])

    # Nothing is stored or submitted; this is only used to build a static site.
    config.secret_key_base = "panlexicon-static-site"

    config.x.site_title = "Panlexicon"
    config.x.site_url = "https://panlexicon.com"
    config.x.site_description = "Panlexicon is a visual thesaurus that shows synonyms and related words as a " \
                                "scannable word cloud. Combine words to narrow in on exactly the word you want."

    # Only words appearing in at least this many thesaurus groups get a static
    # /words/<slug>/ page (see Thesaurus). Every word is still searchable.
    # This keeps the built site under GitHub Pages' 1 GB limit.
    config.x.word_pages_min_groups = 10
  end
end
