# Panlexicon

Panlexicon is a unique thesaurus that provides a quicker and more intuitive process for finding the words you want.

It's a Rails app that is published as a static site with [Parklife](https://github.com/benpickles/parklife) to GitHub Pages. It was previously built with Drupal, then Rails, then Jekyll.

## How it works

- `app/javascript/panlexicon.js` is the single source of the search and rendering logic. The browser uses it (`app/javascript/search.js`, bundled by Vite) for `/?q=` searches, and the build runs it in Node (`scripts/word_pages.js`) to pre-render a page at `/words/<slug>/` for every word in at least `config.x.word_pages_min_groups` thesaurus groups.
- `WordPages` runs that script and caches its output in `tmp/word_pages/` until its inputs change. Set `PANLEXICON_WORD_PAGES_LIMIT=N` to only consider the first N words (or `0` for none) for faster local builds.
- The thesaurus data is `public/words.json` and `public/groups.json`.

## Development

```sh
bin/setup              # install gems and npm packages, render word pages
bin/dev                # http://localhost:3000
bin/rspec              # tests
bin/lint               # RuboCop, Herb and ERB Lint
bin/parklife build     # build the static site into ./build
bin/check-build        # sanity check ./build
```

Pushes to `main` are tested, built and published to the `gh-pages` branch by `.github/workflows/test_and_publish.yml`.
