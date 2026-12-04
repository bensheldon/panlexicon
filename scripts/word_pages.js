// Renders every word's search results with the same core the browser uses.
// Writes one JSON object per line to <output-file>: { slug, title, description, html }.
// Called by _plugins/word_pages.rb during `jekyll build`.
//
// Usage: node scripts/word_pages.js <site-source-dir> <output-file> <baseurl> <min-groups> [limit]
const fs = require('fs');
const path = require('path');

const [sourceDir, outputFile, baseUrl = '', minGroups = '1', limit] = process.argv.slice(2);
const Panlexicon = require(path.join(sourceDir, 'assets/javascripts/panlexicon.js'));
const wordsData = require(path.join(sourceDir, 'words.json'));
const groupsData = require(path.join(sourceDir, 'groups.json'));

const index = Panlexicon.buildIndex(wordsData, groupsData, Number(minGroups));
const out = fs.openSync(outputFile, 'w');
const words = limit ? index.words.slice(0, Number(limit)) : index.words;

for (const word of words) {
  if (!Panlexicon.hasPage(index, word)) {
    continue;
  }
  const searchResult = Panlexicon.search(index, [word.name], baseUrl);
  if (searchResult.error) {
    continue;
  }
  fs.writeSync(out, JSON.stringify({
    slug: index.slugById.get(word.id),
    title: Panlexicon.pageTitle(searchResult.searchWords),
    description: Panlexicon.pageDescription(searchResult),
    html: Panlexicon.renderResults(searchResult)
  }) + '\n');
}

fs.closeSync(out);
