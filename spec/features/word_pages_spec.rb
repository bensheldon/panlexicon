require_relative '../spec_helper'

RSpec.describe 'Word pages' do
  it 'renders the search results for a word without JavaScript' do
    visit "/words/artifice/"

    expect(page).to have_title 'artifice: synonyms and related words | Panlexicon'
    expect(page).to have_css 'h1', text: 'artifice: synonyms and related words'
    expect(page).to have_link 'artifice', class: 'active', href: '/words/artifice/'
    expect(page).to have_link 'chicanery', href: '/words/chicanery/'
    expect(page).not_to have_css 'a[href*="?q="]'
    expect(page).to have_css 'link[rel="canonical"][href="https://panlexicon.com/words/artifice/"]', visible: false
  end

  it 'treats words that differ only by case or punctuation as the same word' do
    visit "/words/mumbo-jumbo/"
    expect(page).to have_title 'mumbo jumbo: synonyms and related words | Panlexicon'
    expect(page).to have_link 'mumbo jumbo', class: 'active', count: 1
    expect(page).not_to have_link 'mumbo-jumbo'
    expect(page).not_to have_link 'Mumbo Jumbo'
  end

  it 'lists word pages in the sitemaps' do
    visit "/sitemap.xml"
    expect(page.body).to include 'https://panlexicon.com/sitemap-words-1.xml'

    visit "/sitemap-words-1.xml"
    expect(page.body).to include 'https://panlexicon.com/words/artifice/'
  end
end
