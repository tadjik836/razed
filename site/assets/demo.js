// Интерактивное демо интерфейса Razed. Логика адресной строки повторяет
// app/lib/url_utils.dart: адрес сайта открывается, текст уходит в поиск.
(function () {
  const root = document.querySelector('[data-browser]');
  if (!root) return;

  const $ = (sel) => root.querySelector(sel);
  const $$ = (sel) => root.querySelectorAll(sel);
  const tabsEl = $('[data-tabs]');
  const viewport = $('[data-viewport]');
  const address = $('[data-address]');
  const progress = $('[data-progress]');
  const menu = $('[data-menu-panel]');

  const shortcuts = [
    ['Википедия', 'ru.wikipedia.org'], ['YouTube', 'youtube.com'], ['GitHub', 'github.com'],
    ['Яндекс', 'ya.ru'], ['Хабр', 'habr.com'], ['Переводчик', 'translate.google.com'],
  ];

  let nextId = 1;
  const tabs = [{ id: nextId++, url: null, history: [] }];
  let current = 0;
  const bookmarks = new Set();

  const escapeHtml = (s) => s.replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
  const host = (url) => { try { return new URL(url).host.replace(/^www\./, ''); } catch (e) { return url; } };
  const pretty = (url) => url.replace(/^https?:\/\/(www\.)?/, '').replace(/\/$/, '');

  function resolve(input) {
    const t = input.trim();
    if (!t) return '';
    if (/^[a-z][a-z0-9+.-]*:\/\//i.test(t)) return t;
    if (!t.includes(' ') && /^[^\s/]+\.\p{L}{2,}(:\d+)?([/?#].*)?$/u.test(t)) return 'https://' + t;
    return 'https://www.google.com/search?q=' + encodeURIComponent(t).replace(/%20/g, '+');
  }

  function label(tab) {
    if (!tab.url) return 'Новая вкладка';
    const u = new URL(tab.url);
    const q = u.searchParams.get('q');
    if (q) return q + ' — поиск';
    return host(tab.url);
  }

  function badge(tab) {
    if (!tab.url) return '<i class="b-badge home"></i>';
    return `<i class="b-badge">${escapeHtml(host(tab.url).charAt(0).toUpperCase())}</i>`;
  }

  function renderTabs() {
    tabsEl.innerHTML = tabs.map((t, i) => `
      <div class="b-tab ${i === current ? 'active' : ''}" data-i="${i}">
        ${badge(t)}<span>${escapeHtml(label(t))}</span>
        <button type="button" data-close="${i}" aria-label="Закрыть вкладку">✕</button>
      </div>`).join('');
    $('[data-count]').textContent = tabs.length;
  }

  function renderView() {
    const tab = tabs[current];
    $$('[data-back]').forEach((b) => { b.disabled = !tab.url; });
    $$('[data-home]').forEach((b) => { b.disabled = !tab.url; });
    const star = $('[data-star]');
    star.style.visibility = tab.url ? 'visible' : 'hidden';
    star.classList.toggle('on', !!tab.url && bookmarks.has(tab.url));
    if (document.activeElement !== address) address.value = tab.url ? pretty(tab.url) : '';

    if (!tab.url) {
      viewport.innerHTML = `
        <div class="b-home">
          <svg class="mark" viewBox="0 0 100 100" aria-hidden="true"><rect width="100" height="100" rx="28"/><path d="M34 73 V50 A20 20 0 0 1 54 30 H62"/><circle cx="70" cy="73" r="8"/></svg>
          <h4>Razed</h4>
          <p>Ничего лишнего. Только интернет.</p>
          <form class="b-search" data-search-form>
            <svg viewBox="0 0 24 24" aria-hidden="true"><circle cx="11" cy="11" r="6.5"/><path d="m16 16 4 4"/></svg>
            <input type="text" placeholder="Что ищем?" autocomplete="off" aria-label="Поиск">
          </form>
          <div class="b-shortcuts">
            ${shortcuts.map(([n, u]) => `<button type="button" class="b-shortcut" data-open="${u}"><i>${n.charAt(0)}</i>${n}</button>`).join('')}
          </div>
        </div>`;
      return;
    }

    const u = new URL(tab.url);
    const q = u.searchParams.get('q');
    const title = q ? `Результаты поиска: «${escapeHtml(q)}»` : escapeHtml(host(tab.url));
    const lines = [92, 78, 85, 60, 88, 70];
    viewport.innerHTML = `
      <article class="b-page">
        <small>${escapeHtml(u.host)}</small>
        <h5>${title}</h5>
        ${lines.slice(0, 3).map((w) => `<div class="sk" style="width:${w}%"></div>`).join('')}
        <div class="sk img"></div>
        ${lines.slice(3).map((w) => `<div class="sk" style="width:${w}%"></div>`).join('')}
        <p class="note">Это демо интерфейса на сайте. В приложении Razed здесь откроется настоящая страница <b>${escapeHtml(pretty(tab.url))}</b> — её отрисует движок Chromium (WebView на Android, WebView2 на Windows).</p>
      </article>`;
  }

  function render() { renderTabs(); renderView(); }

  function load() {
    progress.classList.remove('run');
    void progress.offsetWidth; // перезапуск анимации
    progress.classList.add('run');
  }

  function open(input) {
    const url = resolve(input);
    if (!url) return;
    const tab = tabs[current];
    if (tab.url) tab.history.push(tab.url);
    tab.url = url;
    address.blur();
    load();
    render();
  }

  function back() {
    const tab = tabs[current];
    tab.url = tab.history.pop() || null;
    if (tab.url) load();
    render();
  }

  function home() {
    const tab = tabs[current];
    tab.url = null;
    tab.history = [];
    render();
  }

  root.addEventListener('click', (e) => {
    const close = e.target.closest('[data-close]');
    if (close) {
      e.stopPropagation();
      const i = Number(close.dataset.close);
      if (tabs.length === 1) { tabs[0] = { id: nextId++, url: null, history: [] }; }
      else {
        tabs.splice(i, 1);
        if (i < current || current >= tabs.length) current = Math.max(0, current - 1);
      }
      render();
      return;
    }
    const tabEl = e.target.closest('.b-tab');
    if (tabEl) { current = Number(tabEl.dataset.i); render(); return; }
    if (e.target.closest('[data-new-tab]')) {
      tabs.push({ id: nextId++, url: null, history: [] });
      current = tabs.length - 1;
      render();
      return;
    }
    if (e.target.closest('[data-back]')) { back(); return; }
    if (e.target.closest('[data-home]')) { home(); return; }
    const sc = e.target.closest('[data-open]');
    if (sc) { open(sc.dataset.open); return; }
    if (e.target.closest('[data-star]')) {
      const url = tabs[current].url;
      if (url) { bookmarks.has(url) ? bookmarks.delete(url) : bookmarks.add(url); renderView(); }
      return;
    }
    if (e.target.closest('[data-menu]')) { menu.hidden = !menu.hidden; return; }
    if (!e.target.closest('[data-menu-panel]')) menu.hidden = true;
  });

  root.addEventListener('submit', (e) => {
    e.preventDefault();
    const input = e.target.querySelector('input');
    open(input.value);
  });

  address.addEventListener('focus', () => {
    const url = tabs[current].url;
    address.value = url || '';
    address.select();
  });
  address.addEventListener('blur', () => {
    const url = tabs[current].url;
    address.value = url ? pretty(url) : '';
  });

  // Переключатель Windows / Android
  document.querySelectorAll('[data-device]').forEach((btn) => {
    btn.addEventListener('click', () => {
      document.querySelectorAll('[data-device]').forEach((b) => b.setAttribute('aria-selected', String(b === btn)));
      root.classList.toggle('is-phone', btn.dataset.device === 'phone');
      menu.hidden = true;
    });
  });

  // Кнопки «Копировать» у команд сборки
  document.querySelectorAll('.copy').forEach((btn) => {
    btn.addEventListener('click', async () => {
      const text = btn.parentElement.querySelector('pre').textContent;
      try {
        await navigator.clipboard.writeText(text);
        btn.textContent = 'Скопировано';
      } catch (e) {
        btn.textContent = 'Выделите вручную';
      }
      setTimeout(() => { btn.textContent = 'Копировать'; }, 1600);
    });
  });

  render();
})();
