# frozen_string_literal: true

Rails.application.routes.draw do
  root "pages#home"
  get "about", to: "pages#about", as: :about
  get "search", to: "pages#search", as: :search
  get "404", to: "pages#not_found", as: :not_found

  get "words/:slug", to: "words#show", as: :word
  get "word_pages.json", to: "words#index", as: :word_pages, format: false, defaults: { format: :json }

  get "robots.txt", to: "sitemaps#robots", as: :robots, format: false, defaults: { format: :text }
  get "sitemap.xml", to: "sitemaps#index", as: :sitemap, format: false, defaults: { format: :xml }
  get "sitemap-pages.xml", to: "sitemaps#pages", as: :pages_sitemap, format: false, defaults: { format: :xml }
  get "sitemap-words-:number.xml", to: "sitemaps#words", as: :words_sitemap, format: false, defaults: { format: :xml },
                                   constraints: { number: /\d+/ }
end
