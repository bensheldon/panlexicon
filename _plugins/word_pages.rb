# frozen_string_literal: true

require "json"
require "tempfile"

# Generates a static page at /words/<slug>/ for every word, plus sitemaps for
# them. The HTML comes from scripts/word_pages.js, which runs the same search
# and rendering code (assets/javascripts/panlexicon.js) as the browser.
#
# Set PANLEXICON_WORD_PAGES_LIMIT to only build the first N words (useful for
# fast local builds); set it to 0 to skip word pages entirely.
module Panlexicon
  class WordPagesGenerator < Jekyll::Generator
    safe true
    priority :low

    SITEMAP_SIZE = 40_000

    def generate(site)
      limit = ENV.fetch("PANLEXICON_WORD_PAGES_LIMIT", nil)
      slugs = limit == "0" ? [] : generate_word_pages(site, limit)

      sitemaps = slugs.each_slice(SITEMAP_SIZE).with_index(1).map do |chunk, number|
        name = "sitemap-words-#{number}.xml"
        site.pages << sitemap_page(site, name, chunk)
        name
      end
      site.config["word_sitemaps"] = sitemaps
      site.pages << word_pages_list(site, slugs)
    end

    private

    def generate_word_pages(site, limit)
      script = File.join(site.source, "scripts/word_pages.js")
      slugs = []

      Tempfile.create(["word_pages", ".ndjson"]) do |output|
        command = ["node", script, site.source, output.path, site.baseurl.to_s, site.config.fetch("word_pages_min_groups", 1).to_s, limit].compact
        system(*command, exception: true)

        output.each_line do |line|
          data = JSON.parse(line)
          site.pages << word_page(site, data)
          slugs << data["slug"]
        end
      end

      Jekyll.logger.info "Word pages:", "generated #{slugs.size}"
      slugs
    end

    def word_page(site, data)
      page = Jekyll::PageWithoutAFile.new(site, site.source, "words/#{data['slug']}", "index.html")
      page.content = %(<div id="search-results">\n#{data['html']}\n</div>\n)
      page.data.merge!(
        "layout" => "default",
        "title" => data["title"],
        "description" => data["description"],
        "sitemap" => false
      )
      page
    end

    # Lets single-word searches check for a static page without downloading
    # the full thesaurus data.
    def word_pages_list(site, slugs)
      page = Jekyll::PageWithoutAFile.new(site, site.source, "", "word_pages.json")
      page.content = slugs.to_json
      page.data["layout"] = nil
      page.data["sitemap"] = false
      page
    end

    def sitemap_page(site, name, slugs)
      page = Jekyll::PageWithoutAFile.new(site, site.source, "", name)
      base = site.config["url"].to_s + site.baseurl.to_s
      urls = slugs.map { |slug| "  <url><loc>#{base}/words/#{slug}/</loc></url>" }
      page.content = <<~XML
        <?xml version="1.0" encoding="UTF-8"?>
        <urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
        #{urls.join("\n")}
        </urlset>
      XML
      page.data["layout"] = nil
      page.data["sitemap"] = false
      page
    end
  end
end
