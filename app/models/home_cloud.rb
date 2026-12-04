# frozen_string_literal: true

# The decorative word cloud on the homepage (config/home_cloud.yml).
module HomeCloud
  # Words with a static page link to it; the rest are plain text, so the
  # static HTML never links to ?q= searches.
  def self.words(thesaurus: Thesaurus.instance)
    YAML.load_file(Rails.root.join("config/home_cloud.yml"), symbolize_names: true).map do |entry|
      word = thesaurus.find(entry[:name]) if entry[:weight].positive?
      href = "/words/#{word.slug}/" if word && thesaurus.page?(word)
      SearchResultsComponent::Word.new(name: entry[:name], href:, weight: entry[:weight], active: false)
    end
  end
end
