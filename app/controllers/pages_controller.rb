# frozen_string_literal: true

class PagesController < ApplicationController
  def home
    set_seo(path: root_path, website_schema: true)
    @cloud = HomeCloud.words
  end

  def about
    set_seo(path: about_path(trailing_slash: true), title: "About",
            description: "Learn how Panlexicon, a visual thesaurus built on the Moby Thesaurus, helps you find " \
                         "synonyms and related words faster with an interactive word cloud.")
  end

  # Results are rendered client-side by search.js.
  def search
    set_seo(path: search_path(trailing_slash: true), title: "Search", noindex: true)
  end

  def not_found
    set_seo(path: "/404.html", title: "Page not found", noindex: true)
  end
end
