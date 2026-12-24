// Темы оформления Raze: 6 встроенных + редактирование + свои темы + импорт из Магазина Chrome (manifest.json).
const DEFAULT_THEMES = [
  { id: 'graphite', name: 'Графит',  dark: true,  bg: '#111113', surface: '#19191C', high: '#25252A', text: '#EDEBE7', muted: '#8D8A85', accent: '#F0653F', on: '#16100D', builtin: true },
  { id: 'paper',    name: 'Бумага',  dark: false, bg: '#F3EFE7', surface: '#FBF9F4', high: '#E7E1D6', text: '#1D1B18', muted: '#7A746A', accent: '#D9502C', on: '#FFF8F2', builtin: true },
  { id: 'void',     name: 'Полночь', dark: true,  bg: '#050506', surface: '#0C0C0E', high: '#1A1A1E', text: '#F2F2F0', muted: '#77777C', accent: '#E8E6E1', on: '#0C0C0E', builtin: true },
  { id: 'ocean',    name: 'Глубина', dark: true,  bg: '#0B1620', surface: '#102030', high: '#1A3043', text: '#E3EEF5', muted: '#7E97A8', accent: '#52B8D9', on: '#06141C', builtin: true },
  { id: 'moss',     name: 'Мох',     dark: true,  bg: '#111611', surface: '#182018', high: '#243024', text: '#E6ECDD', muted: '#8A9883', accent: '#A8C96A', on: '#111611', builtin: true },
  { id: 'sand',     name: 'Песок',   dark: false, bg: '#EDE6DA', surface: '#F7F2EA', high: '#DDD3C2', text: '#2A241C', muted: '#857A69', accent: '#3F6B5C', on: '#F7F2EA', builtin: true },
];

(function () {
  const KEY_ACTIVE = 'raze-theme';
  const KEY_LEGACY = 'razed-theme';
  const KEY_CUSTOM = 'raze-custom-themes';
  const KEY_OVERRIDES = 'raze-theme-overrides';

  const HEX_RE = /^#[0-9a-f]{6}$/i;
  const listeners = new Set();

  function safeRead(key, fallback) {
    try {
      const raw = localStorage.getItem(key);
      return raw ? JSON.parse(raw) : fallback;
    } catch (e) {
      return fallback;
    }
  }

  function safeWrite(key, value) {
    try {
      localStorage.setItem(key, JSON.stringify(value));
    } catch (e) {}
  }

  function normHex(value, fallback) {
    if (typeof value === 'string') {
      const v = value.trim();
      if (HEX_RE.test(v)) return v.toUpperCase();
      if (/^#[0-9a-f]{3}$/i.test(v)) {
        return ('#' + v[1] + v[1] + v[2] + v[2] + v[3] + v[3]).toUpperCase();
      }
    }
    return fallback;
  }

  function rgbToHex(rgb, fallback) {
    if (Array.isArray(rgb) && rgb.length >= 3) {
      const h = (n) => Math.max(0, Math.min(255, Math.round(Number(n) || 0))).toString(16).padStart(2, '0');
      return ('#' + h(rgb[0]) + h(rgb[1]) + h(rgb[2])).toUpperCase();
    }
    if (typeof rgb === 'string') return normHex(rgb, fallback);
    return fallback;
  }

  function luminance(hex) {
    const c = normHex(hex, '#111113').slice(1);
    const r = parseInt(c.slice(0, 2), 16) / 255;
    const g = parseInt(c.slice(2, 4), 16) / 255;
    const b = parseInt(c.slice(4, 6), 16) / 255;
    return 0.2126 * r + 0.7152 * g + 0.0722 * b;
  }

  function shiftHex(hex, amount) {
    const c = normHex(hex, '#19191C').slice(1);
    const clampByte = (v) => Math.max(0, Math.min(255, Math.round(v))).toString(16).padStart(2, '0');
    const r = parseInt(c.slice(0, 2), 16) + amount;
    const g = parseInt(c.slice(2, 4), 16) + amount;
    const b = parseInt(c.slice(4, 6), 16) + amount;
    return ('#' + clampByte(r) + clampByte(g) + clampByte(b)).toUpperCase();
  }

  function contrastOn(hex) {
    return luminance(hex) > 0.56 ? '#141210' : '#F7F5F2';
  }

  let customThemes = safeRead(KEY_CUSTOM, []);
  if (!Array.isArray(customThemes)) customThemes = [];

  let overrides = safeRead(KEY_OVERRIDES, {});
  if (!overrides || typeof overrides !== 'object') overrides = {};

  function sanitizeTheme(t, fallback = DEFAULT_THEMES[0]) {
    const bg = normHex(t.bg, fallback.bg);
    const isDark = typeof t.dark === 'boolean' ? t.dark : luminance(bg) < 0.5;
    const accent = normHex(t.accent, fallback.accent);
    return {
      id: String(t.id || 'custom-' + Date.now()).replace(/[^a-z0-9_-]/gi, '').slice(0, 32) || 'custom-' + Date.now(),
      name: String(t.name || 'Своя тема').trim().slice(0, 28) || 'Своя тема',
      dark: isDark,
      bg,
      surface: normHex(t.surface, fallback.surface),
      high: normHex(t.high, fallback.high),
      text: normHex(t.text, isDark ? '#F0EEEA' : '#1B1917'),
      muted: normHex(t.muted, isDark ? '#8E8B86' : '#736D63'),
      accent,
      on: normHex(t.on, contrastOn(accent)),
      builtin: Boolean(t.builtin),
      source: t.source || (t.builtin ? 'builtin' : 'custom'),
      modified: Boolean(t.modified),
    };
  }

  function getAll() {
    const builtins = DEFAULT_THEMES.map((base) => {
      const ov = overrides[base.id];
      return ov ? sanitizeTheme({ ...base, ...ov, id: base.id, builtin: true, modified: true }, base) : { ...base };
    });
    const customs = customThemes.map((c) => sanitizeTheme({ ...c, builtin: false }, DEFAULT_THEMES[0]));
    return [...builtins, ...customs];
  }

  function syncGlobal() {
    window.RAZED_THEMES = getAll();
    window.RAZE_THEMES = window.RAZED_THEMES;
  }

  function escapeAttr(s) {
    return String(s).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
  }

  function renderLists() {
    const all = getAll();
    const activeId = document.documentElement.dataset.theme;
    const html = all
      .map(
        (t) => `
        <button class="swatch" type="button" data-theme-pick="${escapeAttr(t.id)}" title="${escapeAttr(t.name)}" aria-label="Тема «${escapeAttr(t.name)}»" aria-pressed="${String(t.id === activeId)}"
          style="--sw-bg:${t.bg};--sw-surface:${t.high};--sw-accent:${t.accent}">
          <span class="swatch-chip"><i></i><b></b>${t.source === 'chrome' ? '<em class="swatch-tag">CWS</em>' : ''}</span>
          <span class="swatch-name">${escapeAttr(t.name)}</span>
        </button>`,
      )
      .join('');
    document.querySelectorAll('[data-theme-list]').forEach((list) => {
      list.innerHTML = html;
    });
  }

  function notify(active) {
    listeners.forEach((fn) => {
      try { fn(active); } catch (e) {}
    });
  }

  function apply(id) {
    const all = getAll();
    const t = all.find((x) => x.id === id) || all[0];
    const s = document.documentElement.style;
    s.setProperty('--bg', t.bg);
    s.setProperty('--surface', t.surface);
    s.setProperty('--high', t.high);
    s.setProperty('--text', t.text);
    s.setProperty('--muted', t.muted);
    s.setProperty('--accent', t.accent);
    s.setProperty('--on-accent', t.on);
    document.documentElement.dataset.theme = t.id;
    document.documentElement.style.colorScheme = t.dark ? 'dark' : 'light';
    try { localStorage.setItem(KEY_ACTIVE, t.id); } catch (e) {}
    document.querySelectorAll('[data-theme-pick]').forEach((el) => {
      el.setAttribute('aria-pressed', String(el.dataset.themePick === t.id));
    });
    document.querySelectorAll('[data-theme-name]').forEach((el) => {
      el.textContent = t.name;
    });
    notify(t);
    return t;
  }

  function saveTheme(themeData) {
    const base = DEFAULT_THEMES.find((x) => x.id === themeData.id);
    let savedTheme;
    if (base) {
      savedTheme = sanitizeTheme({ ...base, ...themeData, id: base.id, builtin: true, modified: true }, base);
      overrides[base.id] = {
        name: savedTheme.name,
        dark: savedTheme.dark,
        bg: savedTheme.bg,
        surface: savedTheme.surface,
        high: savedTheme.high,
        text: savedTheme.text,
        muted: savedTheme.muted,
        accent: savedTheme.accent,
        on: savedTheme.on,
      };
      safeWrite(KEY_OVERRIDES, overrides);
    } else {
      const id = themeData.id && !DEFAULT_THEMES.some((x) => x.id === themeData.id)
        ? themeData.id
        : 'custom-' + Date.now().toString(36);
      savedTheme = sanitizeTheme({ ...themeData, id, builtin: false }, DEFAULT_THEMES[0]);
      const idx = customThemes.findIndex((c) => c.id === savedTheme.id);
      if (idx >= 0) customThemes[idx] = savedTheme;
      else customThemes.push(savedTheme);
      safeWrite(KEY_CUSTOM, customThemes);
    }
    syncGlobal();
    renderLists();
    apply(savedTheme.id);
    return savedTheme;
  }

  function deleteTheme(id) {
    const isBuiltin = DEFAULT_THEMES.some((x) => x.id === id);
    if (isBuiltin) {
      delete overrides[id];
      safeWrite(KEY_OVERRIDES, overrides);
      syncGlobal();
      renderLists();
      return apply(id);
    }
    customThemes = customThemes.filter((c) => c.id !== id);
    safeWrite(KEY_CUSTOM, customThemes);
    syncGlobal();
    renderLists();
    const fallbackId = document.documentElement.dataset.theme === id ? 'graphite' : document.documentElement.dataset.theme;
    return apply(fallbackId);
  }

  function parseChromeTheme(rawText) {
    let data;
    try {
      data = JSON.parse(rawText);
    } catch (e) {
      throw new Error('Некорректный JSON. Вставьте содержимое manifest.json темы Chrome.');
    }
    const colors = data?.theme?.colors || data?.colors || data;
    if (!colors || typeof colors !== 'object') {
      throw new Error('В JSON не найден блок theme.colors.');
    }
    const bg = rgbToHex(colors.ntp_background || colors.frame || colors.toolbar, '#111113');
    const isDark = luminance(bg) < 0.5;
    const surface = rgbToHex(colors.toolbar || colors.frame, shiftHex(bg, isDark ? 12 : -10));
    const high = rgbToHex(colors.omnibox_background || colors.button_background, shiftHex(surface, isDark ? 18 : -16));
    const text = rgbToHex(colors.ntp_text || colors.tab_text || colors.bookmark_text || colors.omnibox_text, isDark ? '#F0EEEA' : '#1B1917');
    const muted = rgbToHex(colors.tab_background_text, isDark ? shiftHex(text, -88) : shiftHex(text, 88));
    const accent = rgbToHex(colors.toolbar_button_icon || colors.frame_incognito || colors.ntp_link || colors.frame, '#F0653F');
    const on = contrastOn(accent);
    const name = String(data.name || 'Тема Chrome').replace(/^__MSG_.*__$/, 'Тема Chrome').slice(0, 28);
    return { name, dark: isDark, bg, surface, high, text, muted, accent, on, source: 'chrome' };
  }

  function importChromeTheme(rawText, customName) {
    const parsed = parseChromeTheme(rawText);
    if (customName && customName.trim()) parsed.name = customName.trim().slice(0, 28);
    return saveTheme(parsed);
  }

  function exportTheme(id) {
    const t = getAll().find((x) => x.id === id) || getAll()[0];
    const hexToRgb = (h) => {
      const c = normHex(h, '#000000').slice(1);
      return [parseInt(c.slice(0, 2), 16), parseInt(c.slice(2, 4), 16), parseInt(c.slice(4, 6), 16)];
    };
    return JSON.stringify(
      {
        manifest_version: 3,
        name: t.name,
        version: '1.0',
        theme: {
          colors: {
            frame: hexToRgb(t.bg),
            toolbar: hexToRgb(t.surface),
            omnibox_background: hexToRgb(t.high),
            ntp_background: hexToRgb(t.bg),
            ntp_text: hexToRgb(t.text),
            tab_text: hexToRgb(t.text),
            tab_background_text: hexToRgb(t.muted),
            toolbar_button_icon: hexToRgb(t.accent),
          },
        },
      },
      null,
      2,
    );
  }

  syncGlobal();

  let saved = 'graphite';
  try { saved = localStorage.getItem(KEY_ACTIVE) || localStorage.getItem(KEY_LEGACY) || saved; } catch (e) {}
  apply(saved);

  window.RazedTheme = { apply };
  window.RazeTheme = {
    apply,
    getAll,
    getActive: () => getAll().find((x) => x.id === document.documentElement.dataset.theme) || getAll()[0],
    saveTheme,
    deleteTheme,
    parseChromeTheme,
    importChromeTheme,
    exportTheme,
    renderLists,
    onChange: (fn) => {
      listeners.add(fn);
      return () => listeners.delete(fn);
    },
    isModified: (id) => Boolean(overrides[id]),
  };

  document.addEventListener('DOMContentLoaded', () => {
    renderLists();
    document.addEventListener('click', (e) => {
      const btn = e.target.closest('[data-theme-pick]');
      if (btn) apply(btn.dataset.themePick);
    });
    apply(document.documentElement.dataset.theme);
  });
})();
