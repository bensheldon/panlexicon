# frozen_string_literal: true

RSpec.describe "SEO" do
  def page = Capybara.string(response.body)

  it "describes the homepage as a searchable website" do
    get "/"

    expect(page).to have_title "Panlexicon — Visual Thesaurus for Synonyms and Related Words"
    expect(page).to have_css 'link[rel="canonical"][href="https://panlexicon.com/"]', visible: :hidden
    schema = JSON.parse(page.find('script[type="application/ld+json"]', visible: :hidden).text(:all))
    expect(schema).to include("@type" => "WebSite", "url" => "https://panlexicon.com/")
    expect(schema.dig("potentialAction", "target")).to eq "https://panlexicon.com/?q={search_term_string}"
  end

  it "links the homepage cloud to word pages, never to searches" do
    get "/"

    expect(page).to have_link "thesaurus", href: "/words/thesaurus/"
    expect(page).to have_no_css 'a[href*="?q="]'
  end

  it "gives the about page its own title, description and canonical URL" do
    get "/about/"

    expect(page).to have_title "About | Panlexicon"
    expect(page).to have_css 'meta[name="description"][content^="Learn how Panlexicon"]', visible: :hidden
    expect(page).to have_css 'link[rel="canonical"][href="https://panlexicon.com/about/"]', visible: :hidden
    expect(page).to have_no_css 'meta[name="robots"]', visible: :hidden
  end

  it "doesn't index the 404 or search pages" do
    get "/404.html"
    expect(page).to have_css 'meta[name="robots"][content="noindex"]', visible: :hidden

    get "/search/"
    expect(page).to have_css 'meta[name="robots"][content="noindex"]', visible: :hidden
  end

  it "points robots at the sitemap" do
    get "/robots.txt"

    expect(response.media_type).to eq "text/plain"
    expect(response.body).to include "Sitemap: https://panlexicon.com/sitemap.xml"
  end

  it "lists pages and word pages in the sitemaps" do
    get "/sitemap.xml"
    expect(response.body).to include "https://panlexicon.com/sitemap-pages.xml"
    expect(response.body).to include "https://panlexicon.com/sitemap-words-1.xml"
    expect(response.body).to include "https://panlexicon.com/sitemap-words-2.xml"
    expect(response.body).not_to include "sitemap-words-3.xml"

    get "/sitemap-pages.xml"
    expect(response.body).to include "<loc>https://panlexicon.com/</loc>", "<loc>https://panlexicon.com/about/</loc>"
    expect(response.body).not_to include "search", "404"

    get "/sitemap-words-1.xml"
    expect(response.body).to include "https://panlexicon.com/words/artifice/"
    expect(response.body.scan("<url>").size).to eq SitemapsController::WORDS_PER_SITEMAP
  end
end
