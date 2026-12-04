# frozen_string_literal: true

# The Panlexicon search, used to render the static word pages.
#
# This is a port of app/javascript/panlexicon.js, which runs ?q= searches in
# the browser. Keep the two in step; spec/models/thesaurus_spec.rb runs both
# and compares their results.
#
# The source data has variants of the same word ("ad lib"/"ad-lib",
# "cat"/"CAT", "Band Aid"/"band-aid"). Words with the same slug are treated as
# one word everywhere: the variant in the most groups is kept, and the groups
# are rewritten to use it. Only words in at least `min_groups` groups get a
# static page.
class Thesaurus
  MAX_RESULTS = 100
  NUM_WEIGHTS = 6

  Word = Data.define(:id, :name, :slug)
  Result = Data.define(:word, :count, :weight, :search_word)
  SearchResult = Data.define(:search_words, :results, :error) do
    def title
      "#{search_words.map(&:name).join(', ')}: synonyms and related words"
    end

    def description
      # Most groups first; ties keep alphabetical order (a stable sort, as in JS)
      related = results.reject(&:search_word).each_with_index.sort_by { |result, index| [-result.count, index] }
                       .first(8).map { |result, _| result.word.name }
      %(Synonyms and related words for "#{search_words.map(&:name).join(', ')}": ) +
        "#{related.join(', ')}, and more, shown as a visual word cloud."
    end
  end

  def self.slugify(name)
    name.downcase.unicode_normalize(:nfkd).gsub(/[̀-ͯ]/, "").gsub(/[^a-z0-9]+/, "-").delete_prefix("-").delete_suffix("-")
  end

  def self.instance
    @instance ||= new
  end

  class << self
    delegate :search, :word_for_slug, :page?, :page_slugs, to: :instance
  end

  def initialize(words_data: nil, groups_data: nil, min_groups: Rails.configuration.x.word_pages_min_groups)
    words_data ||= JSON.parse(Rails.public_path.join("words.json").read)
    groups_data ||= JSON.parse(Rails.public_path.join("groups.json").read)
    @min_groups = min_groups
    build_index(words_data, groups_data)
  end

  def find(name)
    @by_slug[self.class.slugify(name)]
  end

  def word_for_slug(slug)
    @by_slug[slug]
  end

  def page?(word)
    @groups_by_word_id.fetch(word.id, []).size >= @min_groups
  end

  # Slugs of the words with a static page, in word id order.
  def page_slugs
    @page_slugs ||= @words.select { |word| page?(word) }.map(&:slug)
  end

  def search(names)
    return error(:empty) if names.empty?

    search_words = names.map { |name| find(name) }
    return error(:notfound) if search_words.any?(&:nil?)

    search_ids = search_words.map(&:id)
    # Groups containing the first word that also contain all the others
    other_ids = search_ids.drop(1)
    search_groups = @groups_by_word_id.fetch(search_ids.first, [])
    search_groups = search_groups.select { |group| other_ids.all? { |id| group.include?(id) } } if other_ids.any?
    return error(:noshared) if search_groups.empty?

    counts = search_groups.flatten.tally
    # Most groups first, then lowest id (ids are well under 2**24)
    top = counts.min_by(MAX_RESULTS) { |id, count| (-count << 24) + id }
    results = top.map { |id, count| [@by_id[id], count, search_ids.include?(id)] }
    # Searched words are always in the cloud
    search_words.each do |word|
      results << [word, search_groups.size, true] unless top.any? { |id, _| id == word.id }
    end

    weights = weights_for(results.map { |_, count, _| count })
    results = results.zip(weights).map do |(word, count, search_word), weight|
      Result.new(word:, count:, weight:, search_word:)
    end

    SearchResult.new(search_words:, results: results.sort_by { |result| [result.word.name.downcase, result.word.name] }, error: nil)
  end

  # A single word links to its static page; anything else to a ?q= search.
  def query_path(words)
    return "/" if words.empty?
    return "/words/#{words.first.slug}/" if words.one? && page?(words.first)

    query = words.map { |word| ERB::Util.url_encode(word.name).gsub("%20", "+") }.join(",")
    "/?q=#{query}"
  end

  private

  def error(type)
    SearchResult.new(search_words: [], results: [], error: type)
  end

  def weights_for(counts)
    min, max = counts.minmax
    bucket_size = (max - min).to_f / NUM_WEIGHTS
    counts.map do |count|
      # When every count is equal, everything lands in the top weight
      bucket = bucket_size.zero? ? NUM_WEIGHTS - 1 : ((count - min) / bucket_size).floor
      [bucket, NUM_WEIGHTS - 1].min + 1
    end
  end

  def build_index(words_data, groups_data)
    raw_group_counts = Hash.new(0)
    groups_data.each { |group| group["word_ids"].each { |id| raw_group_counts[id] += 1 } }

    # Pick one canonical word per slug (most groups, then lowest id)
    canonical = {}
    slug_by_id = {}
    words_data.each do |data|
      slug = self.class.slugify(data["name"])
      slug_by_id[data["id"]] = slug
      current = canonical[slug]
      if current.nil? || [-raw_group_counts[data["id"]], data["id"]].<=>([-raw_group_counts[current["id"]], current["id"]]).negative?
        canonical[slug] = data
      end
    end

    @by_slug = canonical.to_h { |slug, data| [slug, Word.new(id: data["id"], name: data["name"], slug:)] }
    @by_id = @by_slug.values.index_by(&:id)
    canonical_id = slug_by_id.transform_values { |slug| @by_slug[slug].id }

    @groups_by_word_id = Hash.new { |hash, key| hash[key] = [] }
    groups_data.each do |group|
      word_ids = group["word_ids"].map { |id| canonical_id[id] }.uniq
      word_ids.each { |id| @groups_by_word_id[id] << word_ids }
    end
    @groups_by_word_id.default_proc = nil

    @words = @by_id.values.sort_by(&:id)
  end
end
