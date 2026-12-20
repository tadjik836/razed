// Те же шесть тем, что и в приложении (app/lib/themes.dart).
window.RAZED_THEMES = [
  { id: 'graphite', name: 'Графит', dark: true,  bg: '#111113', surface: '#19191C', high: '#25252A', text: '#EDEBE7', muted: '#8D8A85', accent: '#F0653F', on: '#16100D' },
  { id: 'paper',    name: 'Бумага', dark: false, bg: '#F3EFE7', surface: '#FBF9F4', high: '#E7E1D6', text: '#1D1B18', muted: '#7A746A', accent: '#D9502C', on: '#FFF8F2' },
  { id: 'void',     name: 'Полночь', dark: true, bg: '#050506', surface: '#0C0C0E', high: '#1A1A1E', text: '#F2F2F0', muted: '#77777C', accent: '#E8E6E1', on: '#0C0C0E' },
  { id: 'ocean',    name: 'Глубина', dark: true, bg: '#0B1620', surface: '#102030', high: '#1A3043', text: '#E3EEF5', muted: '#7E97A8', accent: '#52B8D9', on: '#06141C' },
  { id: 'moss',     name: 'Мох',    dark: true,  bg: '#111611', surface: '#182018', high: '#243024', text: '#E6ECDD', muted: '#8A9883', accent: '#A8C96A', on: '#111611' },
  { id: 'sand',     name: 'Песок',  dark: false, bg: '#EDE6DA', surface: '#F7F2EA', high: '#DDD3C2', text: '#2A241C', muted: '#857A69', accent: '#3F6B5C', on: '#F7F2EA' },
];

(function () {
  const KEY = 'razed-theme';

  function apply(id) {
    const t = RAZED_THEMES.find((x) => x.id === id) || RAZED_THEMES[0];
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
    try { localStorage.setItem(KEY, t.id); } catch (e) {}
    document.querySelectorAll('[data-theme-pick]').forEach((el) => {
      el.setAttribute('aria-pressed', String(el.dataset.themePick === t.id));
    });
    document.querySelectorAll('[data-theme-name]').forEach((el) => { el.textContent = t.name; });
    return t;
  }

  let saved = 'graphite';
  try { saved = localStorage.getItem(KEY) || saved; } catch (e) {}
  apply(saved);

  window.RazedTheme = { apply };

  document.addEventListener('DOMContentLoaded', () => {
    document.querySelectorAll('[data-theme-list]').forEach((list) => {
      list.innerHTML = RAZED_THEMES.map((t) => `
        <button class="swatch" type="button" data-theme-pick="${t.id}" title="${t.name}" aria-label="Тема «${t.name}»"
          style="--sw-bg:${t.bg};--sw-surface:${t.high};--sw-accent:${t.accent}">
          <span class="swatch-chip"><i></i><b></b></span>
          <span class="swatch-name">${t.name}</span>
        </button>`).join('');
    });
    document.addEventListener('click', (e) => {
      const btn = e.target.closest('[data-theme-pick]');
      if (btn) apply(btn.dataset.themePick);
    });
    apply(document.documentElement.dataset.theme);
  });
})();
