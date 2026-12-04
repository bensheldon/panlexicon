# frozen_string_literal: true

require "open3"

# The pre-rendered word pages: the search results for every word that appears
# in at least `word_pages_min_groups` thesaurus groups.
#
# They are rendered by scripts/word_pages.js, which runs the same search and
# rendering code (app/javascript/panlexicon.js) as the browser, and written as
# newline-delimited JSON to tmp/. The file is only rebuilt when its inputs
# change. Pages are read from it on demand, so the ~400 MB of HTML is never all
# held in memory.
#
# Set PANLEXICON_WORD_PAGES_LIMIT to only consider the first N words (useful
# for fast local builds); set it to 0 to skip word pages entirely.
class WordPages
  Page = Data.define(:slug, :title, :description, :html)

  SCRIPT = Rails.root.join("scripts/word_pages.js").freeze
  INPUTS = [SCRIPT, Rails.root.join("app/javascript/panlexicon.js"),
            Rails.public_path.join("words.json"), Rails.public_path.join("groups.json")].freeze

  class << self
    delegate :build, :slugs, :find, :include?, to: :instance

    def instance
      @instance ||= new
    end
  end

  def initialize(min_groups: Rails.configuration.x.word_pages_min_groups,
    limit: ENV.fetch("PANLEXICON_WORD_PAGES_LIMIT", nil))
    @min_groups = min_groups
    @limit = limit.presence
    @mutex = Mutex.new
  end

  # Renders the pages unless they're already up to date.
  def build
    @mutex.synchronize { build_unlocked }
  end

  def slugs
    offsets.keys
  end

  def include?(slug)
    offsets.key?(slug)
  end

  def find(slug)
    offset, length = offsets[slug]
    return unless offset

    Page.new(**JSON.parse(File.binread(output_path, length, offset), symbolize_names: true))
  end

  private

  def output_path
    @output_path ||= Rails.root.join("tmp/word_pages/#{cache_key}.ndjson")
  end

  def cache_key
    @cache_key ||= Digest::SHA256.hexdigest([@min_groups, @limit, *INPUTS.map { |f| Digest::SHA256.file(f).hexdigest }].join("\n"))[0, 16]
  end

  # slug => [byte offset, byte length] of its line in the output file
  def offsets
    @offsets || @mutex.synchronize do
      @offsets ||= begin
        build_unlocked
        index_output
      end
    end
  end

  def build_unlocked
    return if @limit == "0" || output_path.exist?

    FileUtils.rm_rf(output_path.dirname)
    FileUtils.mkdir_p(output_path.dirname)
    partial_path = output_path.sub_ext(".partial")
    command = ["node", SCRIPT.to_s, partial_path.to_s, @min_groups.to_s, @limit].compact
    output, status = Open3.capture2e(*command, chdir: Rails.root.to_s)
    raise "Rendering word pages failed:\n#{output}" unless status.success?

    Rails.logger.info(output.strip)
    File.rename(partial_path, output_path)
  end

  def index_output
    return {} if @limit == "0"

    offsets = {}
    position = 0
    File.open(output_path, "rb") do |file|
      file.each_line do |line|
        slug = line[/\A\{"slug":"([^"]+)"/, 1] or raise "Unexpected word page line at byte #{position}"
        offsets[slug] = [position, line.bytesize].freeze
        position += line.bytesize
      end
    end
    offsets.freeze
  end
end
