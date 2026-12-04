// Panlexicon search core.
//
// Shared by the browser (search.js) and the build (scripts/word_pages.js,
// which pre-renders a static page for every word). Keep it free of DOM and
// Node APIs so both can load it.
(function (root, factory) {
  const Panlexicon = factory();
  if (typeof module === 'object' && module.exports) {
    module.exports = Panlexicon;
  } else {
    root.Panlexicon = Panlexicon;
  }
})(typeof self !== 'undefined' ? self : this, function () {
  const MAX_RESULTS = 100;
  const NUM_WEIGHTS = 6;

  function slugify(name) {
    return name.toLowerCase()
      .normalize('NFKD').replace(/[̀-ͯ]/g, '')
      .replace(/[^a-z0-9]+/g, '-')
      .replace(/^-|-$/g, '');
  }

  function escapeHtml(str) {
    return String(str)
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;');
  }

  // Build lookup tables from words.json and groups.json.
  //
  // The source data has variants of the same word ("ad lib"/"ad-lib",
  // "cat"/"CAT", "Band Aid"/"band-aid"). Words with the same slug are treated
  // as one word everywhere: the variant in the most groups is kept, and the
  // groups are rewritten to use it. Words appearing in fewer than `minGroups`
  // groups don't get a static page.
  function buildIndex(wordsData, groupsData, minGroups) {
    const rawGroupCounts = new Map();
    groupsData.forEach(function (group) {
      group.word_ids.forEach(function (id) {
        rawGroupCounts.set(id, (rawGroupCounts.get(id) || 0) + 1);
      });
    });

    // Pick one canonical word per slug (most groups, then lowest id)
    const bySlug = new Map();
    wordsData.forEach(function (word) {
      const slug = slugify(word.name);
      const current = bySlug.get(slug);
      const count = rawGroupCounts.get(word.id) || 0;
      const currentCount = current ? (rawGroupCounts.get(current.id) || 0) : -1;
      if (!current || count > currentCount || (count === currentCount && word.id < current.id)) {
        bySlug.set(slug, word);
      }
    });

    const byId = new Map();
    const slugById = new Map();
    bySlug.forEach(function (word, slug) {
      byId.set(word.id, word);
      slugById.set(word.id, slug);
    });

    const canonicalId = new Map();
    wordsData.forEach(function (word) {
      canonicalId.set(word.id, bySlug.get(slugify(word.name)).id);
    });

    const groupsByWordId = new Map();
    groupsData.forEach(function (group) {
      const wordIds = Array.from(new Set(group.word_ids.map(function (id) {
        return canonicalId.get(id);
      })));
      const canonicalGroup = { keyword_id: canonicalId.get(group.keyword_id), word_ids: wordIds };

      wordIds.forEach(function (wordId) {
        let list = groupsByWordId.get(wordId);
        if (!list) {
          list = [];
          groupsByWordId.set(wordId, list);
        }
        list.push(canonicalGroup);
      });
    });

    const words = wordsData.filter(function (word) {
      return byId.has(word.id);
    });

    return { minGroups: minGroups || 1, words, byId, bySlug, slugById, groupsByWordId };
  }

  function parseQuery(query) {
    return (query || '').split(',').map(function (name) {
      return name.trim();
    }).filter(Boolean);
  }

  // Any variant of a word finds it: "Ad-Lib", "ad lib" and "ad-lib" all match.
  function findWord(index, name) {
    return index.bySlug.get(slugify(name));
  }

  function hasPage(index, word) {
    return (index.groupsByWordId.get(word.id) || []).length >= index.minGroups;
  }

  function wordUrl(index, word, baseUrl) {
    return `${baseUrl}/words/${index.slugById.get(word.id)}/`;
  }

  // Link for a set of words: a single word gets its static page.
  function queryUrl(index, words, baseUrl) {
    if (words.length === 0) {
      return `${baseUrl}/`;
    }
    if (words.length === 1 && hasPage(index, words[0])) {
      return wordUrl(index, words[0], baseUrl);
    }
    // Keep commas and spaces readable (and the pages small): ?q=noise,loud+sound
    const query = words.map(function (word) {
      return encodeURIComponent(word.name).replace(/%20/g, '+');
    }).join(',');
    return `${baseUrl}/?q=${query}`;
  }

  function assignWeights(results) {
    const counts = results.map(function (result) {
      return result.count;
    });
    const minVal = Math.min(...counts);
    const maxVal = Math.max(...counts);
    const bucketSize = (maxVal - minVal) / NUM_WEIGHTS;

    results.forEach(function (result) {
      // When every count is equal, everything lands in the top weight
      const bucket = bucketSize === 0 ? NUM_WEIGHTS - 1 : Math.floor((result.count - minVal) / bucketSize);
      result.weight = Math.min(bucket, NUM_WEIGHTS - 1) + 1;
    });
  }

  // Returns { error } with one of 'empty', 'notfound', 'noshared',
  // or { searchWords, results } where results are sorted alphabetically.
  function search(index, names, baseUrl) {
    baseUrl = baseUrl || '';
    if (names.length === 0) {
      return { error: 'empty' };
    }

    const searchWords = names.map(function (name) {
      return findWord(index, name);
    });
    if (searchWords.some(function (word) { return !word; })) {
      return { error: 'notfound' };
    }

    const searchIds = searchWords.map(function (word) {
      return word.id;
    });
    const candidateGroups = index.groupsByWordId.get(searchIds[0]) || [];
    const searchGroups = candidateGroups.filter(function (group) {
      return searchIds.every(function (id) {
        return group.word_ids.includes(id);
      });
    });
    if (searchGroups.length === 0) {
      return { error: 'noshared' };
    }

    const countsById = new Map();
    searchGroups.forEach(function (group) {
      group.word_ids.forEach(function (id) {
        countsById.set(id, (countsById.get(id) || 0) + 1);
      });
    });

    const results = Array.from(countsById.entries()).sort(function (a, b) {
      return (b[1] - a[1]) || (a[0] - b[0]);
    }).slice(0, MAX_RESULTS).map(function ([id, count]) {
      return { word: index.byId.get(id), count: count, searchWord: false };
    });

    // Ensure searched words are always in the cloud
    searchWords.forEach(function (searchWord) {
      const inResults = results.find(function (result) {
        return result.word.id === searchWord.id;
      });
      if (inResults) {
        inResults.searchWord = true;
      } else {
        results.push({ word: searchWord, count: searchGroups.length, searchWord: true });
      }
    });

    assignWeights(results);

    results.sort(function (a, b) {
      return a.word.name.localeCompare(b.word.name);
    });

    // Each word links to its own page, so crawlers only ever see word pages.
    // search.js turns clicks into refinements (adding or removing the word).
    results.forEach(function (result) {
      result.link = queryUrl(index, [result.word], baseUrl);
    });

    return { searchWords, results };
  }

  function termsLabel(searchWords) {
    return searchWords.map(function (word) {
      return word.name;
    }).join(', ');
  }

  function pageTitle(searchWords) {
    return `${termsLabel(searchWords)}: synonyms and related words`;
  }

  function pageDescription(searchResult) {
    const related = searchResult.results.filter(function (result) {
      return !result.searchWord;
    }).sort(function (a, b) {
      return b.count - a.count;
    }).slice(0, 8).map(function (result) {
      return result.word.name;
    });
    return `Synonyms and related words for "${termsLabel(searchResult.searchWords)}": ${related.join(', ')}, and more, shown as a visual word cloud.`;
  }

  function errorMessage(error) {
    return {
      empty: 'No search term provided.',
      notfound: 'One or more search terms not found.',
      noshared: 'No shared meaning found.'
    }[error];
  }

  function renderResults(searchResult) {
    if (searchResult.error) {
      return `<p>${errorMessage(searchResult.error)}</p>`;
    }

    const items = searchResult.results.map(function (result) {
      const active = result.searchWord ? ' class="active"' : '';
      return `<li class="w${result.weight}"><a href="${escapeHtml(result.link)}"${active}>${escapeHtml(result.word.name)}</a></li>`;
    }).join('\n');

    return `<h1 class="search-title">${escapeHtml(pageTitle(searchResult.searchWords))}</h1>\n<ul class="search-results">\n${items}\n</ul>`;
  }

  return {
    slugify, buildIndex, parseQuery, findWord, hasPage, wordUrl, queryUrl, search,
    pageTitle, pageDescription, renderResults, errorMessage
  };
});
