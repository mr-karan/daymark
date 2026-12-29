const menu = byId('menu');
const sidebar = byId('sidebar');
const dialog = document.querySelector('dialog');
const search = byId('search-open');
const query = byId('query');
const results = byId('results');
let index;

function drawer(open) {
  sidebar.classList.toggle('open', open);
  menu.setAttribute('aria-expanded', open);
}
menu.onclick = () => drawer(!sidebar.classList.contains('open'));
document.addEventListener('click', event => {
  if (event.target !== menu && !sidebar.contains(event.target)) drawer(false);
});
document.body.classList.add('enhanced');
menu.hidden = false;

function showMatches() {
  if (!index) return;
  const terms = query.value.trim().toLowerCase().split(/\s+/).filter(Boolean);
  const ranked = [];
  for (const item of index) {
    if (!terms.length && item.level !== 1) continue;
    const heading = item.heading.toLowerCase();
    const body = item.text.toLowerCase();
    const title = item.page.toLowerCase();
    let score = 0;
    for (const term of terms) {
      if (heading.includes(term)) score += 12 - item.level;
      else if (title.includes(term)) score += 4;
      else if (body.includes(term)) score++;
      else { score = -1; break; }
    }
    if (score >= 0) ranked.push({item, score});
  }
  ranked.sort((a, b) => b.score - a.score);
  results.replaceChildren();
  if (!ranked.length) results.textContent = 'No matches. Try a shorter phrase.';
  for (const {item} of ranked.slice(0, terms.length ? 12 : index.length)) {
    const link = document.createElement('a');
    link.href = item.url;
    link.textContent = item.heading;
    if (item.level !== 1) {
      const label = document.createElement('small');
      label.textContent = item.page;
      link.append(label);
    }
    link.onclick = () => dialog.close();
    results.append(link);
  }
}

async function openSearch() {
  drawer(false);
  dialog.showModal();
  query.select();
  if (!index) {
    results.textContent = 'Loading…';
    try {
      if (location.protocol === 'file:') {
        await new Promise((resolve, reject) => {
          const script = document.createElement('script');
          script.src = './search-index.js';
          script.onload = resolve;
          script.onerror = reject;
          document.head.append(script);
        });
        index = window.daymarkIndex;
      } else {
        const response = await fetch('./search-index.json');
        if (!response.ok) throw new Error();
        index = await response.json();
      }
    } catch {
      results.textContent = 'Search is unavailable. Browse the links in the docs menu.';
      return;
    }
  }
  showMatches();
}

search.hidden = false;
if (navigator.platform.includes('Mac')) search.querySelector('kbd').textContent = '⌘ K';
search.onclick = openSearch;
byId('close').onclick = () => dialog.close();
query.oninput = showMatches;
document.addEventListener('keydown', event => {
  if ((event.metaKey || event.ctrlKey) && event.key.toLowerCase() === 'k') {
    event.preventDefault();
    if (dialog.open) query.select();
    else openSearch();
  } else if (event.key === 'Escape' && sidebar.classList.contains('open')) {
    drawer(false);
    menu.focus();
  }
});
dialog.onkeydown = event => {
  const first = results.firstElementChild;
  if (event.key === 'Enter' && event.target === query && first) {
    first.click();
  } else if (event.key === 'ArrowDown' || event.key === 'ArrowUp') {
    event.preventDefault();
    const down = event.key === 'ArrowDown';
    const next = event.target === query ? (down ? first : results.lastElementChild)
      : (down ? event.target.nextElementSibling : event.target.previousElementSibling);
    (next || query).focus();
  }
};

const toc = document.querySelectorAll('.toc a');
const sections = [...toc].map(link => document.querySelector(link.hash));
function markSection() {
  const active = sections.findLastIndex(section => section.getBoundingClientRect().top < 160);
  toc.forEach((link, i) => {
    if (i === active) link.setAttribute('aria-current', 'location');
    else link.removeAttribute('aria-current');
  });
}
document.addEventListener('scroll', markSection, {passive: true});
markSection();
