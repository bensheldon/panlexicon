# frozen_string_literal: true

# Runs against ./build. In CI: bin/parklife build && bin/rspec --tag build
RSpec.describe "Site (static build)", :build do
  it_behaves_like "the Panlexicon site"

  it "serves the files GitHub Pages needs" do
    %w[CNAME robots.txt sitemap.xml sitemap-pages.xml sitemap-words-1.xml sitemap-words-2.xml word_pages.json
       words.json groups.json favicon.ico 404.html].each do |file|
      expect(Rails.root.join("build", file)).to exist
    end
  end

  it "shows the 404 page for missing paths" do
    visit "/words/not-a-real-word/"
    expect(page).to have_text "Page not found"
  end
end
