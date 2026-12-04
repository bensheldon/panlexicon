# frozen_string_literal: true

class WordsController < ApplicationController
  def index
    render json: WordPages.slugs
  end

  def show
    @word_page = WordPages.find(params.expect(:slug))
    raise ActionController::RoutingError, "No word page for #{params.expect(:slug)}" unless @word_page

    set_seo(path: word_path(@word_page.slug, trailing_slash: true),
            title: @word_page.title, description: @word_page.description)
  end
end
