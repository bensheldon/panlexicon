# frozen_string_literal: true

RSpec.describe "Word pages" do
  it "renders the search results for a word without JavaScript" do
    get "/words/artifice/"

    expect(response).to have_http_status(:ok)
    page = Capybara.string(response.body)
    expect(page).to have_title "artifice: synonyms and related words | Panlexicon"
    expect(page).to have_css "h1", text: "artifice: synonyms and related words"
    expect(page).to have_link "artifice", class: "active", href: "/words/artifice/"
    expect(page).to have_link "chicanery", href: "/words/chicanery/"
    expect(page).to have_no_css 'a[href*="?q="]'
    expect(page).to have_css 'link[rel="canonical"][href="https://panlexicon.com/words/artifice/"]', visible: :hidden
    expect(page).to have_css 'meta[property="og:url"][content="https://panlexicon.com/words/artifice/"]', visible: :hidden
    expect(page).to have_css %(meta[name="description"][content^='Synonyms and related words for "artifice"']),
                             visible: :hidden
  end

  it "treats words that differ only by case or punctuation as the same word" do
    get "/words/mumbo-jumbo/"

    page = Capybara.string(response.body)
    expect(page).to have_title "mumbo jumbo: synonyms and related words | Panlexicon"
    expect(page).to have_link "mumbo jumbo", class: "active", count: 1
    expect(page).to have_no_link "mumbo-jumbo"
    expect(page).to have_no_link "Mumbo Jumbo"
  end

  it "only has pages for words in enough groups" do
    expect(WordPages.include?("artifice")).to be true
    expect(WordPages.include?("abacist")).to be false
    get "/words/abacist/"
    expect(response).to have_http_status(:not_found)
  end

  it "lists the slugs with pages for single-word search redirects" do
    get "/word_pages.json"

    slugs = response.parsed_body
    expect(slugs).to include("artifice", "mumbo-jumbo")
    expect(slugs).not_to include("abacist")
  end
end
