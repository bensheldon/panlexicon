// Renders every word's search results with the same core the browser uses
// (app/javascript/panlexicon.js). Writes one JSON object per line to
// <output-file>: { slug, title, description, html }. Called by WordPages.build.
//
// Usage: node scripts/word_pages.js <output-file> <min-groups> [limit]
import fs from 'node:fs';
import * as Panlexicon from '../app/javascript/panlexicon.js';

const [outputFile, minGroups = '1', limit] = process.argv.slice(2);
const readJson = (name) => JSON.parse(fs.readFileSync(new URL(`../public/${name}`, import.meta.url)));

const index = Panlexicon.buildIndex(readJson('words.json'), readJson('groups.json'), Number(minGroups));
const out = fs.openSync(outputFile, 'w');
const words = limit ? index.words.slice(0, Number(limit)) : index.words;
let count = 0;

for (const word of words) {
  if (!Panlexicon.hasPage(index, word)) {
    continue;
  }
  const searchResult = Panlexicon.search(index, [word.name], '');
  if (searchResult.error) {
    continue;
  }
  fs.writeSync(out, JSON.stringify({
    slug: index.slugById.get(word.id),
    title: Panlexicon.pageTitle(searchResult.searchWords),
    description: Panlexicon.pageDescription(searchResult),
    html: Panlexicon.renderResults(searchResult)
  }) + '\n');
  count++;
}

fs.closeSync(out);
console.log(`Rendered ${count} word pages`);
