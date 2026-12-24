// Интерактивное демо Raze: закладки (добавление/удаление), свои темы + импорт из Chrome,
// расширенные настройки (raze://settings) и оптимизированный рендеринг.
(function () {
  const LOGO_SVG = `<svg class="mark" viewBox="0 0 100 100" aria-hidden="true"><rect width="100" height="100" rx="26"/><path d="M18 23 L25 27 L27 25 L33 32 L36 30 L41 39 L45 47 L38 45 L35 47 L29 40 L26 42 L22 33 Z"/><path d="M82 23 L75 27 L73 25 L67 32 L64 30 L59 39 L55 47 L62 45 L65 47 L71 40 L74 42 L78 33 Z"/><path d="M12 41 L19 48 L22 40 L26 53 L31 46 L34 55 L40 50 L43 58 L48 54 L50 59 L52 54 L57 58 L60 50 L66 55 L69 46 L74 53 L78 40 L81 48 L88 41 L82 62 L76 60 L73 74 L67 68 L61 81 L55 72 L50 78 L45 72 L39 81 L33 68 L27 74 L24 60 L18 62 Z"/></svg>`;

  const KEY_BOOKMARKS = 'raze-bookmarks';
  const KEY_HISTORY = 'raze-history';
  const KEY_SETTINGS = 'raze-settings';

  const DEFAULT_BOOKMARKS = [
    { id: 'bm-wiki', title: 'Википедия', url: 'https://ru.wikipedia.org' },
    { id: 'bm-yt', title: 'YouTube', url: 'https://youtube.com' },
    { id: 'bm-gh', title: 'GitHub', url: 'https://github.com' },
    { id: 'bm-ya', title: 'Яндекс', url: 'https://ya.ru' },
    { id: 'bm-habr', title: 'Хабр', url: 'https://habr.com' },
    { id: 'bm-tr', title: 'Переводчик', url: 'https://translate.google.com' },
  ];

  const SEARCH_ENGINES = [
    { id: 'google', name: 'Google', template: 'https://www.google.com/search?q=%s' },
    { id: 'yandex', name: 'Яндекс', template: 'https://yandex.ru/search/?text=%s' },
    { id: 'duckduckgo', name: 'DuckDuckGo', template: 'https://duckduckgo.com/?q=%s' },
    { id: 'bing', name: 'Bing', template: 'https://www.bing.com/search?q=%s' },
    { id: 'raze', name: 'Raze Search', template: 'https://razed-search.netlify.app/?q=%s' },
  ];

  const DEFAULT_SETTINGS = {
    engineId: 'google',
    customSearchUrl: 'https://search.brave.com/search?q=%s',
    showBookmarksBar: true,
    homeOnStart: true,
    doNotTrack: true,
    blockTrackers: true,
    blockThirdPartyCookies: true,
    javascriptEnabled: true,
    blockPopups: true,
    memorySaver: true,
    preloadPages: false,
    hardwareAcceleration: true,
    historyLimit: 500,
    extensions: [
      { id: 'ext-ublock', name: 'Защита от рекламы и трекеров', version: '1.0', enabled: true, source: 'builtin' },
      { id: 'ext-dark', name: 'Тёмный режим страниц', version: '1.0', enabled: false, source: 'builtin' },
    ],
  };

  function readJson(key, fallback) {
    try {
      const raw = localStorage.getItem(key);
      return raw ? JSON.parse(raw) : fallback;
    } catch (e) {
      return fallback;
    }
  }

  // Дебаунс записи в localStorage для оптимизации частых обновлений.
  const saveTimers = new Map();
  function scheduleSave(key, value) {
    clearTimeout(saveTimers.get(key));
    saveTimers.set(
      key,
      setTimeout(() => {
        try { localStorage.setItem(key, JSON.stringify(value)); } catch (e) {}
      }, 120),
    );
  }

  const escapeHtml = (s) =>
    String(s).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
  const host = (url) => {
    try { return new URL(url).host.replace(/^www\./, ''); } catch (e) { return url; }
  };
  const pretty = (url) =>
    url.startsWith('raze://') ? url : url.replace(/^https?:\/\/(www\.)?/, '').replace(/\/$/, '');

  let bookmarks = readJson(KEY_BOOKMARKS, null);
  if (!Array.isArray(bookmarks)) bookmarks = DEFAULT_BOOKMARKS.map((b) => ({ ...b }));
  let historyList = readJson(KEY_HISTORY, []);
  if (!Array.isArray(historyList)) historyList = [];
  let settings = { ...DEFAULT_SETTINGS, ...(readJson(KEY_SETTINGS, {}) || {}) };
  if (!Array.isArray(settings.extensions)) settings.extensions = DEFAULT_SETTINGS.extensions.map((e) => ({ ...e }));

  function getEngine() {
    if (settings.engineId === 'custom') {
      const tpl = settings.customSearchUrl && settings.customSearchUrl.includes('%s')
        ? settings.customSearchUrl
        : DEFAULT_SETTINGS.customSearchUrl;
      return { id: 'custom', name: 'Свой поиск', template: tpl };
    }
    return SEARCH_ENGINES.find((e) => e.id === settings.engineId) || SEARCH_ENGINES[0];
  }

  function resolve(input) {
    const t = String(input || '').trim();
    if (!t) return '';
    if (/^raze:\/\//i.test(t)) return t.toLowerCase();
    if (/^[a-z][a-z0-9+.-]*:\/\//i.test(t)) return t;
    if (!t.includes(' ') && /^(localhost|\d{1,3}(\.\d{1,3}){3})(:\d+)?([/?#].*)?$/i.test(t)) return 'http://' + t;
    if (!t.includes(' ') && /^[^\s/]+\.\p{L}{2,}(:\d+)?([/?#].*)?$/u.test(t)) return 'https://' + t;
    const eng = getEngine();
    return eng.template.replace('%s', encodeURIComponent(t).replace(/%20/g, '+'));
  }

  function addBookmark(title, rawUrl) {
    const url = resolve(rawUrl);
    if (!url || url.startsWith('raze://')) return null;
    const cleanTitle = (title || '').trim() || host(url);
    const existing = bookmarks.find((b) => b.url === url);
    if (existing) {
      existing.title = cleanTitle;
      scheduleSave(KEY_BOOKMARKS, bookmarks);
      return existing;
    }
    const entry = { id: 'bm-' + Date.now().toString(36) + Math.random().toString(36).slice(2, 5), title: cleanTitle, url };
    bookmarks.push(entry);
    scheduleSave(KEY_BOOKMARKS, bookmarks);
    return entry;
  }

  function removeBookmarkById(id) {
    bookmarks = bookmarks.filter((b) => b.id !== id);
    scheduleSave(KEY_BOOKMARKS, bookmarks);
  }

  function toggleBookmarkUrl(url, title) {
    const existing = bookmarks.find((b) => b.url === url);
    if (existing) {
      removeBookmarkById(existing.id);
      return false;
    }
    addBookmark(title || host(url), url);
    return true;
  }

  function pushHistory(title, url) {
    if (!url || !url.startsWith('http')) return;
    historyList = historyList.filter((h) => h.url !== url);
    historyList.unshift({ title: title || host(url), url, time: Date.now() });
    const limit = Math.max(50, Math.min(500, Number(settings.historyLimit) || 500));
    if (historyList.length > limit) historyList.length = limit;
    scheduleSave(KEY_HISTORY, historyList);
  }

  function saveSettings() {
    scheduleSave(KEY_SETTINGS, settings);
  }

  // ───────── Редактор тем на лендинге (#theme-studio) ─────────
  function initThemeStudio(container) {
    if (!container || !window.RazeTheme) return;

    let editingId = null;
    let statusMsg = '';
    let statusKind = '';

    function fieldsFor(t) {
      return [
        ['bg', 'Фон'],
        ['surface', 'Панель'],
        ['high', 'Поверхность'],
        ['text', 'Текст'],
        ['muted', 'Вторичный'],
        ['accent', 'Акцент'],
        ['on', 'На акценте'],
      ].map(([k, label]) => `
        <label class="ts-color">
          <input type="color" data-ts-color="${k}" value="${escapeHtml(t[k])}">
          <span><b>${label}</b><small>${escapeHtml(t[k])}</small></span>
        </label>`).join('');
    }

    function renderStudio() {
      const themes = window.RazeTheme.getAll();
      const active = window.RazeTheme.getActive();
      const draft = (editingId && themes.find((x) => x.id === editingId)) || active;
      const isBuiltin = draft.builtin;
      const isMod = isBuiltin && window.RazeTheme.isModified(draft.id);

      container.innerHTML = `
        <div class="ts-grid">
          <div class="ts-card">
            <div class="ts-head">
              <h3>Редактор тем</h3>
              <div class="ts-actions">
                <button type="button" class="ts-btn" data-ts-new>+ Новая тема</button>
              </div>
            </div>
            <div class="ts-row">
              <label class="ts-field">
                <span>Название</span>
                <input type="text" data-ts-name value="${escapeHtml(draft.name)}" maxlength="28" placeholder="Моя тема">
              </label>
              <label class="ts-field ts-select">
                <span>Стиль</span>
                <select data-ts-dark>
                  <option value="true" ${draft.dark ? 'selected' : ''}>Тёмная</option>
                  <option value="false" ${!draft.dark ? 'selected' : ''}>Светлая</option>
                </select>
              </label>
            </div>
            <div class="ts-colors">${fieldsFor(draft)}</div>
            <div class="ts-foot">
              <button type="button" class="ts-btn primary" data-ts-save>Сохранить и применить</button>
              <button type="button" class="ts-btn" data-ts-export>Экспорт JSON</button>
              ${!isBuiltin ? `<button type="button" class="ts-btn danger" data-ts-delete="${escapeHtml(draft.id)}">Удалить</button>` : ''}
              ${isMod ? `<button type="button" class="ts-btn" data-ts-delete="${escapeHtml(draft.id)}">Сбросить</button>` : ''}
            </div>
            ${statusMsg ? `<p class="ts-status ${statusKind}">${escapeHtml(statusMsg)}</p>` : ''}
          </div>

          <div class="ts-card">
            <div class="ts-head">
              <h3>Магазин тем Chrome</h3>
              <a class="ts-link" href="https://chromewebstore.google.com/category/themes" target="_blank" rel="noopener">Открыть Chrome Web Store ↗</a>
            </div>
            <p class="ts-desc">Поддерживается импорт палитры из <code>manifest.json</code> любой темы Магазина Chrome (блок <code>theme.colors</code>). Выберите файл или вставьте JSON:</p>
            <textarea class="ts-json" data-ts-json rows="6" placeholder='{"name": "Midnight Chrome", "theme": {"colors": {"frame": [16, 18, 28], "toolbar": [26, 29, 44], "ntp_text": [238, 241, 250], "toolbar_button_icon": [110, 168, 254]}}}'></textarea>
            <div class="ts-foot">
              <button type="button" class="ts-btn primary" data-ts-import>Импортировать тему</button>
              <label class="ts-btn file-btn">Загрузить manifest.json<input type="file" accept=".json,application/json" data-ts-file hidden></label>
            </div>
          </div>
        </div>
      `;
    }

    function readDraftFromDom() {
      const nameEl = container.querySelector('[data-ts-name]');
      const darkEl = container.querySelector('[data-ts-dark]');
      const data = {
        id: editingId,
        name: nameEl ? nameEl.value : 'Своя тема',
        dark: darkEl ? darkEl.value === 'true' : true,
      };
      container.querySelectorAll('[data-ts-color]').forEach((inp) => {
        data[inp.dataset.tsColor] = inp.value;
      });
      return data;
    }

    container.addEventListener('input', (e) => {
      const colorInp = e.target.closest('[data-ts-color]');
      if (!colorInp) return;
      const small = colorInp.parentElement.querySelector('small');
      if (small) small.textContent = colorInp.value.toUpperCase();
      // Мгновенный живой предпросмотр CSS-переменных
      const map = { bg: '--bg', surface: '--surface', high: '--high', text: '--text', muted: '--muted', accent: '--accent', on: '--on-accent' };
      document.documentElement.style.setProperty(map[colorInp.dataset.tsColor], colorInp.value);
    });

    container.addEventListener('click', async (e) => {
      if (e.target.closest('[data-ts-new]')) {
        const active = window.RazeTheme.getActive();
        const created = window.RazeTheme.saveTheme({ ...active, id: null, name: 'Новая тема', source: 'custom' });
        editingId = created.id;
        statusMsg = 'Создана новая тема — настройте цвета и нажмите «Сохранить».';
        statusKind = 'ok';
        renderStudio();
        return;
      }
      if (e.target.closest('[data-ts-save]')) {
        const saved = window.RazeTheme.saveTheme(readDraftFromDom());
        editingId = saved.id;
        statusMsg = `Тема «${saved.name}» сохранена и применена.`;
        statusKind = 'ok';
        renderStudio();
        return;
      }
      const del = e.target.closest('[data-ts-delete]');
      if (del) {
        const next = window.RazeTheme.deleteTheme(del.dataset.tsDelete);
        editingId = next.id;
        statusMsg = 'Готово — список тем обновлён.';
        statusKind = 'ok';
        renderStudio();
        return;
      }
      if (e.target.closest('[data-ts-export]')) {
        const active = window.RazeTheme.getActive();
        const json = window.RazeTheme.exportTheme(editingId || active.id);
        const ta = container.querySelector('[data-ts-json]');
        if (ta) ta.value = json;
        try { await navigator.clipboard.writeText(json); } catch (err) {}
        statusMsg = 'JSON темы скопирован и вставлен в поле справа.';
        statusKind = 'ok';
        renderStudio();
        return;
      }
      if (e.target.closest('[data-ts-import]')) {
        const ta = container.querySelector('[data-ts-json]');
        if (!ta || !ta.value.trim()) {
          statusMsg = 'Вставьте JSON темы Chrome или выберите файл manifest.json.';
          statusKind = 'err';
          renderStudio();
          return;
        }
        try {
          const imported = window.RazeTheme.importChromeTheme(ta.value);
          editingId = imported.id;
          statusMsg = `Импортирована тема Chrome «${imported.name}».`;
          statusKind = 'ok';
        } catch (err) {
          statusMsg = err.message;
          statusKind = 'err';
        }
        renderStudio();
      }
    });

    container.addEventListener('change', (e) => {
      const fileInp = e.target.closest('[data-ts-file]');
      if (!fileInp || !fileInp.files || !fileInp.files[0]) return;
      const reader = new FileReader();
      reader.onload = () => {
        try {
          const imported = window.RazeTheme.importChromeTheme(String(reader.result || ''));
          editingId = imported.id;
          statusMsg = `Загружена тема из файла: «${imported.name}».`;
          statusKind = 'ok';
        } catch (err) {
          statusMsg = err.message;
          statusKind = 'err';
        }
        renderStudio();
      };
      reader.readAsText(fileInp.files[0]);
    });

    window.RazeTheme.onChange((active) => {
      if (editingId !== active.id) {
        editingId = active.id;
        // Обновляем только если пользователь сейчас не вводит текст в студии
        if (!container.contains(document.activeElement) || document.activeElement.matches('[data-theme-pick]')) {
          renderStudio();
        }
      }
    });

    editingId = window.RazeTheme.getActive().id;
    renderStudio();
  }

  initThemeStudio(document.querySelector('[data-theme-studio]'));

  // ───────── Интерактивное демо браузера ─────────
  const root = document.querySelector('[data-browser]');
  if (!root) return;

  const $ = (sel) => root.querySelector(sel);
  const $$ = (sel) => root.querySelectorAll(sel);
  const tabsEl = $('[data-tabs]');
  const bmBarEl = $('[data-bookmarks-bar]');
  const viewport = $('[data-viewport]');
  const address = $('[data-address]');
  const progress = $('[data-progress]');
  const menu = $('[data-menu-panel]');

  let nextId = 1;
  const tabs = [{ id: nextId++, url: null, history: [], settingsSection: 'appearance' }];
  let current = 0;
  let showAddBookmarkModal = false;

  function label(tab) {
    if (!tab.url) return 'Новая вкладка';
    if (tab.url === 'raze://settings') return 'Настройки';
    if (tab.url === 'raze://extensions') return 'Расширения Chrome';
    try {
      const u = new URL(tab.url);
      const q = u.searchParams.get('q') || u.searchParams.get('text');
      if (q) return q + ' — поиск';
      return host(tab.url);
    } catch (e) {
      return tab.url;
    }
  }

  function badge(tab) {
    if (!tab.url) return '<i class="b-badge home"></i>';
    if (tab.url.startsWith('raze://')) return '<i class="b-badge sys">⚙</i>';
    return `<i class="b-badge">${escapeHtml(host(tab.url).charAt(0).toUpperCase())}</i>`;
  }

  function renderTabs() {
    tabsEl.innerHTML = tabs
      .map(
        (t, i) => `
      <div class="b-tab ${i === current ? 'active' : ''}" data-i="${i}">
        ${badge(t)}<span>${escapeHtml(label(t))}</span>
        <button type="button" data-close="${i}" aria-label="Закрыть вкладку">✕</button>
      </div>`,
      )
      .join('');
    const countEl = $('[data-count]');
    if (countEl) countEl.textContent = tabs.length;
  }

  function renderBookmarksBar() {
    if (!bmBarEl) return;
    if (!settings.showBookmarksBar) {
      bmBarEl.hidden = true;
      return;
    }
    bmBarEl.hidden = false;
    bmBarEl.innerHTML =
      bookmarks
        .map(
          (b) => `
        <span class="b-bm-item">
          <button type="button" class="b-bm-link" data-open="${escapeHtml(b.url)}" title="${escapeHtml(b.url)}">
            <i>${escapeHtml((b.title || host(b.url)).charAt(0).toUpperCase())}</i>
            <span>${escapeHtml(b.title)}</span>
          </button>
          <button type="button" class="b-bm-del" data-bm-remove="${escapeHtml(b.id)}" aria-label="Удалить закладку ${escapeHtml(b.title)}">×</button>
        </span>`,
        )
        .join('') +
      `<button type="button" class="b-bm-add" data-bm-add-open title="Добавить закладку">+ Добавить</button>`;
  }

  function syncToolbar() {
    const tab = tabs[current];
    $$('[data-back]').forEach((b) => { b.disabled = !tab.url; });
    $$('[data-home]').forEach((b) => { b.disabled = !tab.url; });
    const star = $('[data-star]');
    const canBookmark = Boolean(tab.url && !tab.url.startsWith('raze://'));
    star.style.visibility = canBookmark ? 'visible' : 'hidden';
    star.classList.toggle('on', canBookmark && bookmarks.some((b) => b.url === tab.url));
    const eng = getEngine();
    address.placeholder = `Поиск в ${eng.name} или адрес`;
    if (document.activeElement !== address) address.value = tab.url ? pretty(tab.url) : '';
  }

  function renderHome() {
    const eng = getEngine();
    return `
      <div class="b-home">
        ${LOGO_SVG}
        <h4>Raze</h4>
        <p>Chromium · свои темы · ничего лишнего.</p>
        <form class="b-search" data-search-form>
          <svg viewBox="0 0 24 24" aria-hidden="true"><circle cx="11" cy="11" r="6.5"/><path d="m16 16 4 4"/></svg>
          <input type="text" placeholder="Поиск в ${escapeHtml(eng.name)} или адрес" autocomplete="off" aria-label="Поиск">
        </form>
        <div class="b-shortcuts">
          ${bookmarks
            .map(
              (b) => `
            <div class="b-shortcut-wrap">
              <button type="button" class="b-shortcut" data-open="${escapeHtml(b.url)}" title="${escapeHtml(b.url)}">
                <i>${escapeHtml((b.title || host(b.url)).charAt(0).toUpperCase())}</i>
                <span>${escapeHtml(b.title)}</span>
              </button>
              <button type="button" class="b-shortcut-del" data-bm-remove="${escapeHtml(b.id)}" aria-label="Удалить закладку">×</button>
            </div>`,
            )
            .join('')}
          <button type="button" class="b-shortcut b-shortcut-add" data-bm-add-open>
            <i>+</i>
            <span>Добавить</span>
          </button>
        </div>
        ${showAddBookmarkModal ? `
          <form class="b-bm-modal" data-bm-add-form>
            <b>Новая закладка</b>
            <input name="title" type="text" placeholder="Название (например, GitHub)" maxlength="32" required>
            <input name="url" type="text" placeholder="Адрес (например, github.com)" required>
            <div class="b-bm-modal-actions">
              <button type="submit" class="ts-btn primary">Добавить</button>
              <button type="button" class="ts-btn" data-bm-add-close>Отмена</button>
            </div>
          </form>
        ` : ''}
      </div>`;
  }

  function renderSettings(tab) {
    const sec = tab.settingsSection || 'appearance';
    const nav = [
      ['appearance', 'Внешний вид'],
      ['search', 'Поисковая система'],
      ['bookmarks', 'Закладки'],
      ['privacy', 'Приватность'],
      ['performance', 'Производительность'],
      ['extensions', 'Магазин Chrome'],
      ['system', 'Система'],
    ];
    const themes = window.RazeTheme ? window.RazeTheme.getAll() : [];
    const activeTheme = window.RazeTheme ? window.RazeTheme.getActive() : null;

    let body = '';
    if (sec === 'appearance') {
      body = `
        <h3>Внешний вид и темы</h3>
        <div class="s-group">
          <div class="s-row">
            <div><b>Показывать панель закладок</b><span>Быстрый доступ к вашим сайтам под строкой адреса</span></div>
            <label class="s-toggle"><input type="checkbox" data-set="showBookmarksBar" ${settings.showBookmarksBar ? 'checked' : ''}><i></i></label>
          </div>
          <div class="s-row">
            <div><b>Активная тема: ${escapeHtml(activeTheme ? activeTheme.name : '')}</b><span>Выберите, создайте или импортируйте тему Магазина Chrome</span></div>
            <button type="button" class="ts-btn" data-open="https://chromewebstore.google.com/category/themes">Магазин тем ↗</button>
          </div>
        </div>
        <div class="s-theme-grid">
          ${themes.map((t) => `
            <button type="button" class="swatch" data-theme-pick="${escapeHtml(t.id)}" aria-pressed="${String(activeTheme && t.id === activeTheme.id)}"
              style="--sw-bg:${t.bg};--sw-surface:${t.high};--sw-accent:${t.accent}">
              <span class="swatch-chip"><i></i><b></b></span>
              <span class="swatch-name">${escapeHtml(t.name)}</span>
            </button>`).join('')}
        </div>
        <form class="s-mini-form" data-s-chrome-theme>
          <b>Импорт темы из Chrome (manifest.json)</b>
          <textarea name="json" rows="3" placeholder='{"name":"Neon","theme":{"colors":{"frame":[10,12,20],"toolbar":[18,22,34],"toolbar_button_icon":[0,220,255]}}}'></textarea>
          <button type="submit" class="ts-btn primary">Импортировать</button>
        </form>
      `;
    } else if (sec === 'search') {
      body = `
        <h3>Поисковая система</h3>
        <div class="s-group">
          ${SEARCH_ENGINES.map((eng) => `
            <label class="s-row click">
              <div><b>${escapeHtml(eng.name)}</b><span>${escapeHtml(eng.template)}</span></div>
              <input type="radio" name="engine" data-set-engine="${eng.id}" ${settings.engineId === eng.id ? 'checked' : ''}>
            </label>`).join('')}
          <label class="s-row click">
            <div><b>Свой поисковик</b><span>Используйте <code>%s</code> для запроса</span></div>
            <input type="radio" name="engine" data-set-engine="custom" ${settings.engineId === 'custom' ? 'checked' : ''}>
          </label>
        </div>
        <div class="s-mini-form">
          <input type="text" data-set-text="customSearchUrl" value="${escapeHtml(settings.customSearchUrl)}" placeholder="https://example.com/search?q=%s">
        </div>
      `;
    } else if (sec === 'bookmarks') {
      body = `
        <h3>Управление закладками (${bookmarks.length})</h3>
        <form class="s-mini-form inline" data-s-bm-add>
          <input name="title" type="text" placeholder="Название" maxlength="32">
          <input name="url" type="text" placeholder="Адрес сайта" required>
          <button type="submit" class="ts-btn primary">Добавить</button>
        </form>
        <div class="s-group">
          ${bookmarks.length ? bookmarks.map((b) => `
            <div class="s-row">
              <div><b>${escapeHtml(b.title)}</b><span>${escapeHtml(pretty(b.url))}</span></div>
              <button type="button" class="ts-btn danger" data-bm-remove="${escapeHtml(b.id)}">Удалить</button>
            </div>`).join('') : `<div class="s-row"><div><b>Закладок нет</b><span>Добавьте любой сайт выше или нажмите звёздочку</span></div></div>`}
        </div>
        <button type="button" class="ts-btn" data-bm-reset>Восстановить стандартные закладки</button>
      `;
    } else if (sec === 'privacy') {
      body = `
        <h3>Приватность и безопасность</h3>
        <div class="s-group">
          <div class="s-row">
            <div><b>Блокировка трекеров и рекламы</b><span>Отсекает известные рекламные и аналитические скрипты</span></div>
            <label class="s-toggle"><input type="checkbox" data-set="blockTrackers" ${settings.blockTrackers ? 'checked' : ''}><i></i></label>
          </div>
          <div class="s-row">
            <div><b>Заголовок Do Not Track</b><span>Просит сайты не отслеживать ваши посещения</span></div>
            <label class="s-toggle"><input type="checkbox" data-set="doNotTrack" ${settings.doNotTrack ? 'checked' : ''}><i></i></label>
          </div>
          <div class="s-row">
            <div><b>Блокировать сторонние cookie</b><span>Защищает от межсайтового трекинга</span></div>
            <label class="s-toggle"><input type="checkbox" data-set="blockThirdPartyCookies" ${settings.blockThirdPartyCookies ? 'checked' : ''}><i></i></label>
          </div>
          <div class="s-row">
            <div><b>Разрешить JavaScript</b><span>Отключайте только для строгой экономии или безопасности</span></div>
            <label class="s-toggle"><input type="checkbox" data-set="javascriptEnabled" ${settings.javascriptEnabled ? 'checked' : ''}><i></i></label>
          </div>
          <div class="s-row">
            <div><b>Блокировать всплывающие окна</b><span>Как в Chrome — запрещает автооткрытие вкладок</span></div>
            <label class="s-toggle"><input type="checkbox" data-set="blockPopups" ${settings.blockPopups ? 'checked' : ''}><i></i></label>
          </div>
          <div class="s-row">
            <div><b>История посещений (${historyList.length})</b><span>Хранится только локально на устройстве</span></div>
            <button type="button" class="ts-btn danger" data-clear-history>Очистить историю</button>
          </div>
        </div>
      `;
    } else if (sec === 'performance') {
      body = `
        <h3>Производительность</h3>
        <div class="s-group">
          <div class="s-row">
            <div><b>Экономия памяти</b><span>Выгружает неактивные вкладки для снижения расхода ОЗУ</span></div>
            <label class="s-toggle"><input type="checkbox" data-set="memorySaver" ${settings.memorySaver ? 'checked' : ''}><i></i></label>
          </div>
          <div class="s-row">
            <div><b>Предзагрузка страниц</b><span>Ускоряет переходы за счёт предварительного DNS-запроса</span></div>
            <label class="s-toggle"><input type="checkbox" data-set="preloadPages" ${settings.preloadPages ? 'checked' : ''}><i></i></label>
          </div>
          <div class="s-row">
            <div><b>Аппаратное ускорение</b><span>Передаёт отрисовку страниц GPU (Chromium)</span></div>
            <label class="s-toggle"><input type="checkbox" data-set="hardwareAcceleration" ${settings.hardwareAcceleration ? 'checked' : ''}><i></i></label>
          </div>
        </div>
      `;
    } else if (sec === 'extensions') {
      body = `
        <h3>Расширения и Магазин Chrome</h3>
        <p class="s-note">Raze построен вокруг Chromium. Настоящие <code>.crx</code> расширения Chrome Web Store требуют полноценную Chromium-оболочку (CEF / Electron / Chromium fork) — в этом веб-демо и Flutter WebView поддерживаются прямые ссылки на магазин и <b>импорт тем Chrome (manifest.json)</b>.</p>
        <div class="s-ext-links">
          <a class="ts-btn primary" href="https://chromewebstore.google.com/" target="_blank" rel="noopener">Открыть Chrome Web Store ↗</a>
          <a class="ts-btn" href="https://chromewebstore.google.com/category/themes" target="_blank" rel="noopener">Темы Chrome ↗</a>
        </div>
        <div class="s-group">
          ${settings.extensions.map((ext) => `
            <div class="s-row">
              <div><b>${escapeHtml(ext.name)}</b><span>Версия ${escapeHtml(ext.version)}</span></div>
              <label class="s-toggle"><input type="checkbox" data-ext-toggle="${escapeHtml(ext.id)}" ${ext.enabled ? 'checked' : ''}><i></i></label>
            </div>`).join('')}
        </div>
      `;
    } else {
      body = `
        <h3>Система и Raze 1.0</h3>
        <div class="s-group">
          <div class="s-row"><div><b>Горячие клавиши</b><span>Ctrl+T, Ctrl+W, Ctrl+L, F5, Alt+←</span></div></div>
          <div class="s-row"><div><b>Сброс всех настроек</b><span>Вернёт закладки, поисковик и параметры к стандартным</span></div><button type="button" class="ts-btn danger" data-reset-all>Сбросить</button></div>
        </div>
      `;
    }

    return `
      <div class="b-settings">
        <aside class="b-settings-nav">
          ${nav.map(([id, name]) => `<button type="button" class="${id === sec ? 'active' : ''}" data-s-nav="${id}">${name}</button>`).join('')}
        </aside>
        <div class="b-settings-body">${body}</div>
      </div>`;
  }

  function renderView() {
    const tab = tabs[current];
    syncToolbar();
    if (!tab.url) {
      viewport.innerHTML = renderHome();
      return;
    }
    if (tab.url === 'raze://settings' || tab.url === 'raze://extensions') {
      if (tab.url === 'raze://extensions') tab.settingsSection = 'extensions';
      viewport.innerHTML = renderSettings(tab);
      return;
    }
    let u;
    try { u = new URL(tab.url); } catch (e) { u = { host: tab.url, searchParams: new URLSearchParams() }; }
    const q = u.searchParams.get('q') || u.searchParams.get('text');
    const title = q ? `Результаты поиска: «${escapeHtml(q)}»` : escapeHtml(host(tab.url));
    viewport.innerHTML = `
      <article class="b-page">
        <small>${escapeHtml(u.host)}</small>
        <h5>${title}</h5>
        <div class="sk" style="width:92%"></div>
        <div class="sk" style="width:78%"></div>
        <div class="sk" style="width:85%"></div>
        <div class="sk img"></div>
        <div class="sk" style="width:60%"></div>
        <div class="sk" style="width:88%"></div>
        <p class="note">Это интерактивное демо интерфейса. В настольной сборке Raze на Chromium здесь откроется <b>${escapeHtml(pretty(tab.url))}</b>${settings.blockTrackers ? ' с включённой защитой от трекеров' : ''}.</p>
      </article>`;
  }

  function render() {
    renderTabs();
    renderBookmarksBar();
    renderView();
  }

  function load() {
    progress.classList.remove('run');
    void progress.offsetWidth;
    progress.classList.add('run');
  }

  function open(input) {
    const url = resolve(input);
    if (!url) return;
    const tab = tabs[current];
    if (tab.url) tab.history.push(tab.url);
    tab.url = url;
    if (url === 'raze://extensions') tab.settingsSection = 'extensions';
    if (url === 'raze://settings') tab.settingsSection = 'appearance';
    showAddBookmarkModal = false;
    address.blur();
    if (!url.startsWith('raze://')) {
      pushHistory(label(tab), url);
      load();
    }
    render();
  }

  function back() {
    const tab = tabs[current];
    tab.url = tab.history.pop() || null;
    if (tab.url && !tab.url.startsWith('raze://')) load();
    render();
  }

  function home() {
    const tab = tabs[current];
    tab.url = null;
    tab.history = [];
    showAddBookmarkModal = false;
    render();
  }

  root.addEventListener('click', (e) => {
    const bmDel = e.target.closest('[data-bm-remove]');
    if (bmDel) {
      e.stopPropagation();
      removeBookmarkById(bmDel.dataset.bmRemove);
      renderBookmarksBar();
      syncToolbar();
      renderView();
      return;
    }
    if (e.target.closest('[data-bm-add-open]')) {
      showAddBookmarkModal = true;
      renderView();
      const titleInput = viewport.querySelector('[data-bm-add-form] input[name="title"]');
      if (titleInput) titleInput.focus();
      return;
    }
    if (e.target.closest('[data-bm-add-close]')) {
      showAddBookmarkModal = false;
      renderView();
      return;
    }
    if (e.target.closest('[data-bm-reset]')) {
      bookmarks = DEFAULT_BOOKMARKS.map((b) => ({ ...b }));
      scheduleSave(KEY_BOOKMARKS, bookmarks);
      render();
      return;
    }
    const sNav = e.target.closest('[data-s-nav]');
    if (sNav) {
      tabs[current].settingsSection = sNav.dataset.sNav;
      renderView();
      return;
    }
    if (e.target.closest('[data-clear-history]')) {
      historyList = [];
      scheduleSave(KEY_HISTORY, historyList);
      renderView();
      return;
    }
    if (e.target.closest('[data-reset-all]')) {
      settings = { ...DEFAULT_SETTINGS, extensions: DEFAULT_SETTINGS.extensions.map((x) => ({ ...x })) };
      bookmarks = DEFAULT_BOOKMARKS.map((b) => ({ ...b }));
      historyList = [];
      saveSettings();
      scheduleSave(KEY_BOOKMARKS, bookmarks);
      scheduleSave(KEY_HISTORY, historyList);
      render();
      return;
    }
    if (e.target.closest('[data-open-settings]')) {
      menu.hidden = true;
      open('raze://settings');
      return;
    }
    if (e.target.closest('[data-open-extensions]')) {
      menu.hidden = true;
      open('raze://extensions');
      return;
    }
    const close = e.target.closest('[data-close]');
    if (close) {
      e.stopPropagation();
      const i = Number(close.dataset.close);
      if (tabs.length === 1) tabs[0] = { id: nextId++, url: null, history: [], settingsSection: 'appearance' };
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
      tabs.push({ id: nextId++, url: null, history: [], settingsSection: 'appearance' });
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
      if (url && !url.startsWith('raze://')) {
        toggleBookmarkUrl(url, label(tabs[current]));
        renderBookmarksBar();
        syncToolbar();
      }
      return;
    }
    if (e.target.closest('[data-menu]')) { menu.hidden = !menu.hidden; return; }
    if (!e.target.closest('[data-menu-panel]')) menu.hidden = true;
  });

  root.addEventListener('change', (e) => {
    const toggle = e.target.closest('[data-set]');
    if (toggle) {
      settings[toggle.dataset.set] = toggle.checked;
      saveSettings();
      renderBookmarksBar();
      return;
    }
    const engRadio = e.target.closest('[data-set-engine]');
    if (engRadio) {
      settings.engineId = engRadio.dataset.setEngine;
      saveSettings();
      syncToolbar();
      return;
    }
    const extToggle = e.target.closest('[data-ext-toggle]');
    if (extToggle) {
      const ext = settings.extensions.find((x) => x.id === extToggle.dataset.extToggle);
      if (ext) {
        ext.enabled = extToggle.checked;
        saveSettings();
      }
    }
  });

  root.addEventListener('input', (e) => {
    const txt = e.target.closest('[data-set-text]');
    if (txt) {
      settings[txt.dataset.setText] = txt.value;
      saveSettings();
    }
  });

  root.addEventListener('submit', (e) => {
    e.preventDefault();
    if (e.target.matches('[data-bm-add-form], [data-s-bm-add]')) {
      const fd = new FormData(e.target);
      addBookmark(String(fd.get('title') || ''), String(fd.get('url') || ''));
      showAddBookmarkModal = false;
      render();
      return;
    }
    if (e.target.matches('[data-s-chrome-theme]')) {
      const fd = new FormData(e.target);
      const raw = String(fd.get('json') || '').trim();
      if (raw && window.RazeTheme) {
        try {
          window.RazeTheme.importChromeTheme(raw);
          renderView();
        } catch (err) {
          e.target.querySelector('textarea').placeholder = err.message;
          e.target.querySelector('textarea').value = '';
        }
      }
      return;
    }
    const input = e.target.querySelector('input');
    if (input) open(input.value);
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

  if (window.RazeTheme) {
    window.RazeTheme.onChange(() => {
      if (tabs[current].url === 'raze://settings') renderView();
    });
  }

  document.querySelectorAll('[data-device]').forEach((btn) => {
    btn.addEventListener('click', () => {
      document.querySelectorAll('[data-device]').forEach((b) => b.setAttribute('aria-selected', String(b === btn)));
      root.classList.toggle('is-phone', btn.dataset.device === 'phone');
      menu.hidden = true;
    });
  });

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
