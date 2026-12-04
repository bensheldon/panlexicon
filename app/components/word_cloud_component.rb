# frozen_string_literal: true

# The homepage's word cloud. Words with a static page link to it; the rest
# are plain text, so the static HTML never links to ?q= searches.
class WordCloudComponent < ViewComponent::Base
  def initialize(words:, word_pages: WordPages)
    super()
    @words = words
    @word_pages = word_pages
  end

  def link?(word)
    @word_pages.include?(word.slug)
  end
end
