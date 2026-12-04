# frozen_string_literal: true

class ApplicationController < ActionController::Base
  helper_method :seo

  private

  # Title, description and canonical URL for the page's <head>; see SeoTagsComponent.
  def seo
    @seo ||= { path: request.path }
  end

  def set_seo(**options)
    seo.merge!(options)
  end
end
