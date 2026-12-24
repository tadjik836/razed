// Управление презентацией Razed: масштабирование 16:9, листание, полный экран и смена темы.
(function () {
  const deck = document.querySelector('[data-deck]');
  const stage = document.querySelector('[data-stage]');
  if (!deck || !stage) return;

  const slides = Array.from(stage.querySelectorAll('.slide'));
  const progressBar = document.querySelector('[data-progress-bar]');
  const countEl = document.querySelector('[data-count]');
  const total = slides.length;
  if (!total) return;

  function clamp(n) {
    return Math.max(0, Math.min(total - 1, n));
  }

  function initialIndex() {
    const raw = window.location.hash.replace('#', '');
    const parsed = Number.parseInt(raw, 10);
    return Number.isFinite(parsed) && parsed >= 1 ? clamp(parsed - 1) : 0;
  }

  let current = initialIndex();

  function fit() {
    const padX = 24;
    const padY = 24;
    const availW = Math.max(100, deck.clientWidth - padX);
    const availH = Math.max(100, deck.clientHeight - padY);
    const scale = Math.min(availW / 1280, availH / 720);
    stage.style.setProperty('--scale', String(scale));
  }

  function render() {
    slides.forEach((slide, i) => {
      const isActive = i === current;
      slide.classList.toggle('active', isActive);
      slide.setAttribute('aria-hidden', String(!isActive));
    });
    if (countEl) countEl.textContent = `${current + 1} / ${total}`;
    if (progressBar) progressBar.style.width = `${((current + 1) / total) * 100}%`;
    const nextHash = `#${current + 1}`;
    if (window.location.hash !== nextHash) {
      history.replaceState(null, '', nextHash);
    }
  }

  function go(index) {
    const next = clamp(index);
    if (next === current) return;
    current = next;
    render();
  }

  function toggleFullscreen() {
    try {
      if (document.fullscreenElement) {
        document.exitFullscreen();
      } else {
        document.documentElement.requestFullscreen();
      }
    } catch (e) {
      // Fullscreen may be blocked inside embedded frames.
    }
  }

  function cycleTheme() {
    const api = window.RazeTheme || window.RazedTheme;
    const themes = (window.RazeTheme && window.RazeTheme.getAll()) || window.RAZED_THEMES;
    if (!Array.isArray(themes) || !themes.length || !api) return;
    const activeId = document.documentElement.dataset.theme;
    const idx = themes.findIndex((t) => t.id === activeId);
    const next = themes[(idx + 1) % themes.length];
    api.apply(next.id);
  }

  window.addEventListener('keydown', (e) => {
    if (e.target && /^(INPUT|TEXTAREA|SELECT)$/.test(e.target.tagName)) return;
    if (e.key === 'ArrowRight' || e.key === 'PageDown' || (e.key === ' ' && !e.shiftKey)) {
      e.preventDefault();
      go(current + 1);
    } else if (e.key === 'ArrowLeft' || e.key === 'PageUp' || (e.key === ' ' && e.shiftKey)) {
      e.preventDefault();
      go(current - 1);
    } else if (e.key === 'Home') {
      e.preventDefault();
      go(0);
    } else if (e.key === 'End') {
      e.preventDefault();
      go(total - 1);
    } else if (e.key === 'f' || e.key === 'F' || e.key === 'а' || e.key === 'А') {
      e.preventDefault();
      toggleFullscreen();
    } else if (e.key === 't' || e.key === 'T' || e.key === 'е' || e.key === 'Е') {
      e.preventDefault();
      cycleTheme();
    }
  });

  deck.addEventListener('click', (e) => {
    if (e.target.closest('a, button, input, [data-theme-pick]')) return;
    const rect = deck.getBoundingClientRect();
    const x = e.clientX - rect.left;
    if (x < rect.width * 0.25) go(current - 1);
    else if (x > rect.width * 0.75) go(current + 1);
  });

  let touchStartX = null;
  deck.addEventListener('touchstart', (e) => {
    touchStartX = e.touches[0].clientX;
  }, { passive: true });
  deck.addEventListener('touchend', (e) => {
    if (touchStartX === null) return;
    const dx = e.changedTouches[0].clientX - touchStartX;
    touchStartX = null;
    if (Math.abs(dx) > 50) {
      go(dx < 0 ? current + 1 : current - 1);
    }
  }, { passive: true });

  window.addEventListener('hashchange', () => {
    go(initialIndex());
  });
  window.addEventListener('resize', fit);

  fit();
  render();
})();
