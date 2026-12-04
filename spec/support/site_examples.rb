# frozen_string_literal: true

# What a visitor sees in a browser. These run twice: against the Rails app
# (spec/system/site_spec.rb) and against the static site Parklife built from it
# (spec/build/site_spec.rb), so CI checks the same behavior in dev and in
# what's published.
RSpec.shared_examples "the Panlexicon site" do
  it "can add and remove terms to the search" do
    visit "/"

    fill_in "q", with: "artifice"
    find_by_id("search").native.send_keys(:return)

    expect(page).to have_current_path "/words/artifice/"
    expect(page).to have_link "artifice", class: "active"

    click_on "chicanery"
    expect(page).to have_current_path "/?q=artifice,chicanery"
    expect(page).to have_link "chicanery", class: "active"
    expect(page).to have_link "ruse", class: ""

    click_on "chicanery"
    expect(page).to have_current_path "/words/artifice/"
    expect(page).to have_link "chicanery", class: ""
  end

  it "finds a word by any of its variants" do
    visit "/?q=Mumbo-Jumbo"
    expect(page).to have_current_path "/words/mumbo-jumbo/"
  end

  it "renders searches for words without a static page" do
    visit "/?q=abacist"

    expect(page).to have_link "abacist", class: "active"
    expect(page).to have_current_path "/?q=abacist"
    expect(page).to have_title "abacist: synonyms and related words | Panlexicon"
  end

  it "returns a message when no results are found" do
    visit "/"

    fill_in "q", with: ""
    find_by_id("search").native.send_keys(:return)

    expect(page).to have_text "No search term provided."
  end

  it "returns a message when the search term is not found" do
    visit "/"

    fill_in "q", with: "zxcvbnm"
    find_by_id("search").native.send_keys(:return)

    expect(page).to have_text "One or more search terms not found."
  end

  it "returns a message when there is no intersection of search terms" do
    visit "/"

    fill_in "q", with: "airplane, banana"
    find_by_id("search").native.send_keys(:return)

    expect(page).to have_text "No shared meaning found."
  end

  it "renders word pages that work without JavaScript" do
    visit "/words/artifice/"

    expect(page).to have_title "artifice: synonyms and related words | Panlexicon"
    expect(page).to have_css "h1", text: "artifice: synonyms and related words"
    expect(page).to have_link "chicanery", href: "/words/chicanery/"
    expect(page).to have_no_css 'a[href*="?q="]'
    expect(page).to have_css 'link[rel="canonical"][href="https://panlexicon.com/words/artifice/"]', visible: :hidden
  end

  it "links the homepage cloud to word pages" do
    visit "/"
    click_on "thesaurus"

    expect(page).to have_current_path "/words/thesaurus/"
    expect(page).to have_link "thesaurus", class: "active"
  end

  it "has an about page" do
    visit "/about/"
    expect(page).to have_css "h1", text: "About Panlexicon"
    expect(page).to have_css "img[src='/assets/images/ben.jpg']"
  end
end
