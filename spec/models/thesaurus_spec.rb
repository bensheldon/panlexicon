# frozen_string_literal: true

require "open3"

RSpec.describe Thesaurus do
  subject(:thesaurus) { described_class.instance }

  # Thesaurus is a port of app/javascript/panlexicon.js, which runs ?q=
  # searches in the browser. Run both and compare.
  describe "parity with panlexicon.js" do
    let(:queries) do
      [["artifice"], ["Mumbo-Jumbo"], ["abacist"], %w[artifice chicanery], %w[loud noise], %w[airplane banana], ["zxcvbnm"], []] +
        thesaurus.page_slugs.each_slice(500).map { |slice| [thesaurus.word_for_slug(slice.first).name] }
    end

    let(:javascript) do
      script = <<~JS
        import fs from "node:fs";
        import * as Panlexicon from "./app/javascript/panlexicon.js";
        const read = (name) => JSON.parse(fs.readFileSync(`public/${name}`));
        const index = Panlexicon.buildIndex(read("words.json"), read("groups.json"), #{Rails.configuration.x.word_pages_min_groups});
        const searches = #{queries.to_json}.map((names) => {
          const result = Panlexicon.search(index, names, "");
          if (result.error) return { error: result.error };
          return {
            title: Panlexicon.pageTitle(result.searchWords),
            description: Panlexicon.pageDescription(result),
            results: result.results.map((r) => [r.word.name, r.link, r.weight, r.searchWord]),
          };
        });
        const pageSlugs = index.words.filter((word) => Panlexicon.hasPage(index, word)).map((word) => index.slugById.get(word.id));
        process.stdout.write(JSON.stringify({ searches, pageSlugs }));
      JS
      output, status = Open3.capture2("node", "--input-type=module", stdin_data: script, chdir: Rails.root.to_s)
      raise "node failed" unless status.success?

      JSON.parse(output)
    end

    def ruby_search(names)
      result = thesaurus.search(names)
      return { "error" => result.error.to_s } if result.error

      {
        "title" => result.title,
        "description" => result.description,
        "results" => result.results.map { |r| [r.word.name, thesaurus.query_path([r.word]), r.weight, r.search_word] },
      }
    end

    it "gives the same results, titles and descriptions" do
      expect(queries.size).to be > 100
      queries.zip(javascript["searches"]).each do |names, expected|
        expect(ruby_search(names)).to eq(expected), "search for #{names.inspect} differs"
      end
    end

    it "gives the same words pages" do
      expect(thesaurus.page_slugs).to eq javascript["pageSlugs"]
    end
  end

  it "merges words that differ only by case or punctuation" do
    expect(thesaurus.find("Mumbo-Jumbo")).to eq thesaurus.find("mumbo jumbo")
    expect(thesaurus.word_for_slug("mumbo-jumbo").name).to eq "mumbo jumbo"
  end

  it "only gives pages to words in enough groups" do
    expect(thesaurus.page?(thesaurus.find("artifice"))).to be true
    expect(thesaurus.page?(thesaurus.find("abacist"))).to be false
  end
end
