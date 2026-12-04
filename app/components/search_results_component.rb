# frozen_string_literal: true

# A word cloud: the search results on a word page, or the homepage cloud.
#
# Keep the markup in step with renderResults() in app/javascript/panlexicon.js,
# which renders ?q= searches in the browser.
class SearchResultsComponent < ViewComponent::Base
  # weight is 1-6; 0 is the Panlexicon logo word on the homepage. A word
  # without an href is shown as plain text.
  Word = Data.define(:name, :href, :weight, :active) do
    def css_class
      weight.zero? ? "word-panlexicon" : "w#{weight}"
    end
  end

  def self.from_search(search_result, thesaurus: Thesaurus.instance)
    words = search_result.results.map do |result|
      Word.new(name: result.word.name, href: thesaurus.query_path([result.word]), weight: result.weight,
               active: result.search_word)
    end
    new(title: search_result.title, words:)
  end

  def initialize(words:, title: nil)
    super()
    @words = words
    @title = title
  end
end
