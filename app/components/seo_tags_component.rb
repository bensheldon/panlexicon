# frozen_string_literal: true

# <title>, description, canonical URL, Open Graph and Twitter tags, plus the
# WebSite/SearchAction JSON-LD on the homepage.
class SeoTagsComponent < ViewComponent::Base
  def initialize(path:, title: nil, description: nil, noindex: false, website_schema: false)
    super()
    @path = path
    @page_title = title
    @description = description
    @noindex = noindex
    @website_schema = website_schema
  end

  def title
    if @page_title
      "#{@page_title} | #{site_title}"
    else
      "#{site_title} — Visual Thesaurus for Synonyms and Related Words"
    end
  end

  def description
    @description.presence || site_config.site_description
  end

  def canonical_url
    absolute_url(@path)
  end

  def noindex?
    @noindex
  end

  def website_schema
    return unless @website_schema

    {
      "@context": "https://schema.org",
      "@type": "WebSite",
      name: site_title,
      url: absolute_url("/"),
      description:,
      potentialAction: {
        "@type": "SearchAction",
        target: "#{absolute_url('/')}?q={search_term_string}",
        "query-input": "required name=search_term_string",
      },
    }
  end

  private

  def site_title
    site_config.site_title
  end

  def absolute_url(path)
    site_config.site_url + path
  end

  def site_config
    Rails.configuration.x
  end
end
