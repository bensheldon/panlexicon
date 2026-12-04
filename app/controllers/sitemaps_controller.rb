# frozen_string_literal: true

class SitemapsController < ApplicationController
  WORDS_PER_SITEMAP = 40_000

  def self.word_sitemap_count
    (Thesaurus.page_slugs.size.to_f / WORDS_PER_SITEMAP).ceil
  end

  def robots
  end

  def index
    @word_sitemap_numbers = (1..self.class.word_sitemap_count).to_a
  end

  # Every indexable page other than word pages.
  def pages
    @paths = [root_path, about_path(trailing_slash: true)]
  end

  def words
    slugs = Thesaurus.page_slugs.each_slice(WORDS_PER_SITEMAP).to_a[params[:number].to_i - 1]
    raise ActionController::RoutingError, "No word sitemap #{params[:number]}" unless slugs

    @paths = slugs.map { |slug| word_path(slug, trailing_slash: true) }
    render :pages
  end
end
