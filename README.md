# Panlexicon

Panlexicon is a unique thesaurus that provides a quicker and more intuitive process for finding the words you want.

It's a Rails app that is published as a static site with [Parklife](https://github.com/benpickles/parklife) to GitHub Pages. It was previously built with Drupal, then Rails, then Jekyll.

## How it works

- `app/models/thesaurus.rb` runs the search in Ruby. The build uses it to render a page at `/words/<slug>/` for every word in at least `config.x.word_pages_min_groups` thesaurus groups (about 60k pages).
- `app/javascript/panlexicon.js` is the same algorithm in JavaScript. The browser uses it (`app/javascript/search.js`, bundled by Vite) for `/?q=` searches that combine words. `spec/models/thesaurus_spec.rb` runs both and checks that they agree, so change them together.
- The thesaurus data is `public/words.json` and `public/groups.json`.

## Development

```sh
bin/setup              # install gems and npm packages, render word pages
bin/dev                # http://localhost:3000
bin/rspec              # tests against the Rails app
bin/lint               # RuboCop, Herb and ERB Lint
bin/parklife build     # build the static site into ./build
bin/check-build        # sanity check ./build
bin/rspec --tag build  # browser tests against ./build
```

In development nothing is pre-built: Rails renders every page, including the word pages, on request.

The browser tests in `spec/support/site_examples.rb` run against both the Rails app and the static build, so CI checks that the published site behaves like the one you develop against. Pushes to `main` are tested, built and published to the `gh-pages` branch by `.github/workflows/test_and_publish.yml`.
