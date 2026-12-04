# frozen_string_literal: true

class WordsController < ApplicationController
  # The slugs with a static page, so single-word searches in the browser can
  # redirect without downloading the thesaurus.
  def index
    render json: Thesaurus.page_slugs
  end

  def show
    word = Thesaurus.word_for_slug(params.expect(:slug))
    raise ActionController::RoutingError, "No word page for #{params[:slug]}" unless word && Thesaurus.page?(word)

    @search_result = Thesaurus.search([word.name])
    set_seo(path: word_path(word.slug, trailing_slash: true),
            title: @search_result.title, description: @search_result.description)
  end
end
