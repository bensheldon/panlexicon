// Client-side search for /?q= queries. Queries for a single word that has a
// pre-rendered page redirect there (checked against word_pages.json); everything else is rendered here using
// the same Panlexicon core that renders the static word pages.
function fetchJson(path) {
  return fetch(window.jekyllSiteBaseUrl + path).then(function (response) {
    return response.json();
  });
}

function setMeta(selector, attr, value) {
  const el = document.querySelector(selector);
  if (el) {
    el.setAttribute(attr, value);
  }
}

function updateSeo(index, searchResult) {
  const baseUrl = window.jekyllSiteBaseUrl;
  const title = `${Panlexicon.pageTitle(searchResult.searchWords)} | Panlexicon`;
  const description = Panlexicon.pageDescription(searchResult);
  const url = window.location.origin + Panlexicon.queryUrl(index, searchResult.searchWords, baseUrl);

  document.title = title;
  setMeta('meta[name="description"]', 'content', description);
  setMeta('meta[property="og:title"]', 'content', title);
  setMeta('meta[property="og:description"]', 'content', description);
  setMeta('meta[property="og:url"]', 'content', url);
  setMeta('link[rel="canonical"]', 'href', url);
}

// Clicking a word in the cloud refines the current search: a searched
// (active) word is removed, any other word is added. The link's href (the
// word's own page) is still used for crawlers, new tabs and modified clicks.
document.addEventListener('click', function (event) {
  const link = event.target.closest('ul.search-results a');
  if (!link || event.defaultPrevented || event.button !== 0 ||
      event.metaKey || event.ctrlKey || event.shiftKey || event.altKey) {
    return;
  }

  const cloud = link.closest('ul.search-results');
  const searched = Array.from(cloud.querySelectorAll('a.active')).map(function (a) {
    return a.textContent;
  });
  // The homepage cloud has no searched words; plain navigation is right there.
  if (searched.length === 0) {
    return;
  }

  const name = link.textContent;
  const names = link.classList.contains('active')
    ? searched.filter(function (n) { return n !== name; })
    : searched.concat([name]);

  event.preventDefault();
  if (names.length === 0) {
    window.location.href = `${window.jekyllSiteBaseUrl}/`;
  } else {
    const query = names.map(function (n) {
      return encodeURIComponent(n).replace(/%20/g, '+');
    }).join(',');
    window.location.href = `${window.jekyllSiteBaseUrl}/?q=${query}`;
  }
});

window.addEventListener('load', function () {
  const urlParams = new URLSearchParams(window.location.search);
  if (!urlParams.has('q')) {
    return;
  }

  const baseUrl = window.jekyllSiteBaseUrl;
  const names = Panlexicon.parseQuery(urlParams.get('q'));
  const resultsEl = document.getElementById('search-results');
  const searchInput = document.getElementById('search');

  searchInput.value = names.join(', ');

  if (names.length === 0) {
    resultsEl.innerHTML = Panlexicon.renderResults({ error: 'empty' });
    return;
  }

  resultsEl.innerHTML = '<p>Loading...</p>';

  // word_pages.json lists the slugs with a static page, so single-word
  // searches can redirect without downloading the thesaurus data.
  const pageCheck = names.length === 1 ? fetchJson('/word_pages.json') : Promise.resolve([]);
  pageCheck.then(function (pageSlugs) {
    const slug = Panlexicon.slugify(names[0]);
    if (names.length === 1 && pageSlugs.includes(slug)) {
      window.location.replace(`${baseUrl}/words/${slug}/`);
      return;
    }
    return Promise.all([fetchJson('/words.json'), fetchJson('/groups.json')]).then(render);
  });

  function render([wordsData, groupsData]) {
    const index = Panlexicon.buildIndex(wordsData, groupsData, window.panlexiconWordPagesMinGroups);
    const searchResult = Panlexicon.search(index, names, baseUrl);
    resultsEl.innerHTML = Panlexicon.renderResults(searchResult);
    if (!searchResult.error) {
      updateSeo(index, searchResult);
    }
  }
});
