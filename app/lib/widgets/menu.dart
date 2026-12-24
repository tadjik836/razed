import 'package:flutter/material.dart';

import '../app_state.dart';
import '../themes.dart';
import '../url_utils.dart';
import 'common.dart';
import 'tab_view.dart';

Future<void> _sheet(BuildContext context, WidgetBuilder builder) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: const BoxConstraints(maxWidth: 560),
    builder: builder,
  );
}

void _push(BuildContext context, Widget page) {
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
}

/// Главное меню браузера Raze.
void showBrowserMenu(BuildContext context) {
  _sheet(context, (sheetContext) {
    final app = AppScope.of(sheetContext);
    final p = app.palette;

    void go(Widget page) {
      Navigator.pop(sheetContext);
      _push(context, page);
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
              child: Text('Тема', style: TextStyle(color: p.muted, fontSize: 12, letterSpacing: 0.6)),
            ),
            const SizedBox(height: 92, child: ThemePicker(compact: true)),
            const SizedBox(height: 8),
            _MenuItem(
              icon: Icons.add_rounded,
              label: 'Новая вкладка',
              onTap: () {
                Navigator.pop(sheetContext);
                app.newTab();
              },
            ),
            _MenuItem(
              icon: Icons.star_outline_rounded,
              label: 'Закладки',
              trailing: '${app.bookmarks.length}',
              onTap: () => go(const BookmarksPage()),
            ),
            _MenuItem(
              icon: Icons.history_rounded,
              label: 'История',
              onTap: () => go(const HistoryPage()),
            ),
            _MenuItem(
              icon: Icons.extension_outlined,
              label: 'Магазин Chrome',
              onTap: () {
                Navigator.pop(sheetContext);
                app.open('https://chromewebstore.google.com/category/themes');
              },
            ),
            _MenuItem(
              icon: Icons.tune_rounded,
              label: 'Расширенные настройки',
              onTap: () => go(const SettingsPage()),
            ),
          ],
        ),
      ),
    );
  });
}

class _MenuItem extends StatelessWidget {
  const _MenuItem({required this.icon, required this.label, required this.onTap, this.trailing});

  final IconData icon;
  final String label;
  final String? trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).palette;
    return ListTile(
      leading: Icon(icon, color: p.text),
      title: Text(label, style: TextStyle(color: p.text, fontWeight: FontWeight.w500)),
      trailing: trailing == null ? null : Text(trailing!, style: TextStyle(color: p.muted)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      onTap: onTap,
    );
  }
}

/// Список вкладок для телефона.
void showTabsSheet(BuildContext context) {
  _sheet(context, (sheetContext) {
    final app = AppScope.of(sheetContext);
    final p = app.palette;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.7),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 12, 4),
              child: Row(
                children: [
                  Text(
                    'Вкладки · ${app.tabs.length}',
                    style: TextStyle(color: p.text, fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  FilledButton.icon(
                    onPressed: () {
                      app.newTab();
                      Navigator.pop(sheetContext);
                    },
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Новая'),
                  ),
                ],
              ),
            ),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                itemCount: app.tabs.length,
                itemBuilder: (context, i) {
                  final t = app.tabs[i];
                  final selected = i == app.current;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: ListTile(
                      tileColor: selected ? p.surfaceHigh : null,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: selected ? BorderSide(color: p.accent, width: 1.2) : BorderSide.none,
                      ),
                      leading: SiteBadge(url: t.url, home: t.isHome, size: 28),
                      title: Text(t.label, maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: p.text)),
                      subtitle: t.isHome
                          ? null
                          : Text(displayHost(t.url!), maxLines: 1,
                              style: TextStyle(color: p.muted, fontSize: 12)),
                      trailing: IconButton(
                        icon: Icon(Icons.close_rounded, color: p.muted),
                        onPressed: () => app.closeTab(i),
                      ),
                      onTap: () {
                        app.selectTab(i);
                        Navigator.pop(sheetContext);
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  });
}

/// Выбор темы: встроенные + пользовательские + импортированные из Chrome.
class ThemePicker extends StatelessWidget {
  const ThemePicker({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final cards = [
      for (final palette in app.allPalettes)
        _ThemeCard(
          palette: palette,
          selected: palette.id == app.themeId,
          onTap: () => app.setTheme(palette.id),
          onLongPress: palette.builtin ? null : () => app.deleteCustomTheme(palette.id),
        ),
    ];
    if (compact) {
      return ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        itemCount: cards.length,
        separatorBuilder: (context, i) => const SizedBox(width: 10),
        itemBuilder: (context, i) => cards[i],
      );
    }
    return Wrap(spacing: 12, runSpacing: 12, children: cards);
  }
}

class _ThemeCard extends StatelessWidget {
  const _ThemeCard({
    required this.palette,
    required this.selected,
    required this.onTap,
    this.onLongPress,
  });

  final RazedPalette palette;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final current = AppScope.of(context).palette;
    final p = palette;
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 92,
            height: 62,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: p.background,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected ? current.accent : current.muted.withValues(alpha: 0.2),
                width: selected ? 2 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 10,
                  decoration: BoxDecoration(color: p.surfaceHigh, borderRadius: BorderRadius.circular(5)),
                ),
                const Spacer(),
                Row(
                  children: [
                    Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(color: p.accent, borderRadius: BorderRadius.circular(4)),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Container(
                        height: 5,
                        decoration: BoxDecoration(color: p.muted, borderRadius: BorderRadius.circular(3)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 5),
          Text(
            p.name,
            style: TextStyle(
              color: selected ? current.text : current.muted,
              fontSize: 12,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}

class _EntryList extends StatelessWidget {
  const _EntryList({
    required this.title,
    required this.entries,
    required this.emptyText,
    required this.onRemove,
    this.actions = const [],
    this.showTime = false,
  });

  final String title;
  final List<SiteEntry> entries;
  final String emptyText;
  final void Function(SiteEntry) onRemove;
  final List<Widget> actions;
  final bool showTime;

  String _time(DateTime t) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(t.day)}.${two(t.month)} ${two(t.hour)}:${two(t.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = app.palette;
    return Scaffold(
      appBar: AppBar(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        actions: actions,
      ),
      body: entries.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(emptyText, textAlign: TextAlign.center, style: TextStyle(color: p.muted)),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              itemCount: entries.length,
              itemBuilder: (context, i) {
                final e = entries[i];
                return ListTile(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  leading: SiteBadge(url: e.url, size: 30),
                  title: Text(
                    e.title.isEmpty ? displayHost(e.url) : e.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: p.text),
                  ),
                  subtitle: Text(
                    showTime ? '${_time(e.time)} · ${displayHost(e.url)}' : prettyUrl(e.url),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: p.muted, fontSize: 12),
                  ),
                  trailing: IconButton(
                    icon: Icon(Icons.close_rounded, color: p.muted, size: 19),
                    tooltip: 'Удалить',
                    onPressed: () => onRemove(e),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    app.open(e.url);
                  },
                );
              },
            ),
    );
  }
}

class BookmarksPage extends StatelessWidget {
  const BookmarksPage({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return _EntryList(
      title: 'Закладки',
      entries: app.bookmarks,
      emptyText: 'Закладок пока нет.\nНажмите «+» сверху или звёздочку рядом с адресом.',
      onRemove: app.removeBookmark,
      actions: [
        IconButton(
          icon: const Icon(Icons.add_rounded),
          tooltip: 'Добавить закладку',
          onPressed: () => showAddBookmarkDialog(context),
        ),
        TextButton(
          onPressed: app.resetBookmarks,
          child: const Text('Сбросить'),
        ),
      ],
    );
  }
}

class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return _EntryList(
      title: 'История',
      entries: app.history,
      showTime: true,
      emptyText: 'История пуста.',
      onRemove: app.removeHistory,
      actions: [
        if (app.history.isNotEmpty)
          TextButton(onPressed: app.clearHistory, child: const Text('Очистить')),
      ],
    );
  }
}

Future<void> _showChromeThemeImportDialog(BuildContext context) async {
  final app = AppScope.read(context);
  final p = app.palette;
  final ctrl = TextEditingController();
  String? error;

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) => AlertDialog(
        backgroundColor: p.surface,
        title: Text('Импорт темы Chrome', style: TextStyle(color: p.text)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Вставьте JSON из manifest.json темы Магазина Chrome (блок theme.colors):',
              style: TextStyle(color: p.muted, fontSize: 13),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: ctrl,
              maxLines: 6,
              style: TextStyle(color: p.text, fontSize: 12),
              decoration: InputDecoration(
                errorText: error,
                hintText: '{"name":"Midnight","theme":{"colors":{"frame":[16,18,28],"toolbar":[26,29,44],"toolbar_button_icon":[82,184,217]}}}',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
          FilledButton(
            onPressed: () {
              try {
                final imported = app.importChromeTheme(ctrl.text);
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Импортирована тема «${imported.name}»')),
                );
              } catch (e) {
                setDialogState(() => error = 'Некорректный JSON темы Chrome');
              }
            },
            child: const Text('Импортировать'),
          ),
        ],
      ),
    ),
  );
  ctrl.dispose();
}

Future<void> _showCustomThemeDialog(BuildContext context) async {
  final app = AppScope.read(context);
  final base = app.palette;
  final nameCtrl = TextEditingController(text: 'Моя тема');
  final bgCtrl = TextEditingController(text: colorToHex(base.background));
  final surfaceCtrl = TextEditingController(text: colorToHex(base.surface));
  final accentCtrl = TextEditingController(text: colorToHex(base.accent));

  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: base.surface,
      title: Text('Создать свою тему', style: TextStyle(color: base.text)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(controller: nameCtrl, style: TextStyle(color: base.text), decoration: const InputDecoration(labelText: 'Название')),
          TextField(controller: bgCtrl, style: TextStyle(color: base.text), decoration: const InputDecoration(labelText: 'Фон (#RRGGBB)')),
          TextField(controller: surfaceCtrl, style: TextStyle(color: base.text), decoration: const InputDecoration(labelText: 'Панель (#RRGGBB)')),
          TextField(controller: accentCtrl, style: TextStyle(color: base.text), decoration: const InputDecoration(labelText: 'Акцент (#RRGGBB)')),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
        FilledButton(
          onPressed: () {
            final created = RazedPalette.fromJson({
              'id': 'custom-${DateTime.now().millisecondsSinceEpoch}',
              'name': nameCtrl.text,
              'bg': bgCtrl.text,
              'surface': surfaceCtrl.text,
              'high': colorToHex(base.surfaceHigh),
              'text': colorToHex(base.text),
              'muted': colorToHex(base.muted),
              'accent': accentCtrl.text,
              'source': 'custom',
            });
            app.saveCustomTheme(created);
            Navigator.pop(ctx);
          },
          child: const Text('Сохранить'),
        ),
      ],
    ),
  );
  nameCtrl.dispose();
  bgCtrl.dispose();
  surfaceCtrl.dispose();
  accentCtrl.dispose();
}

/// Расширенные настройки в стиле Chrome.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = app.palette;

    Widget heading(String text) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 10),
          child: Text(text.toUpperCase(),
              style: TextStyle(color: p.muted, fontSize: 12, letterSpacing: 1.2)),
        );

    Widget toggleTile(String key, String title, String subtitle, bool value) =>
        SwitchListTile(
          title: Text(title, style: TextStyle(color: p.text)),
          subtitle: Text(subtitle, style: TextStyle(color: p.muted, fontSize: 12.5)),
          value: value,
          onChanged: (v) => app.updateBool(key, v),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('Расширенные настройки', style: TextStyle(fontWeight: FontWeight.w700))),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          heading('Внешний вид и темы'),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: ThemePicker(),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonalIcon(
                  onPressed: () => _showCustomThemeDialog(context),
                  icon: const Icon(Icons.palette_outlined, size: 18),
                  label: const Text('Создать тему'),
                ),
                FilledButton.tonalIcon(
                  onPressed: () => _showChromeThemeImportDialog(context),
                  icon: const Icon(Icons.download_rounded, size: 18),
                  label: const Text('Импорт темы Chrome'),
                ),
              ],
            ),
          ),
          toggleTile('showBookmarksBar', 'Показывать панель закладок', 'Быстрый доступ под адресной строкой', app.showBookmarksBar),
          heading('Поисковая система'),
          for (final e in searchEngines)
            ListTile(
              title: Text(e.name, style: TextStyle(color: p.text)),
              trailing: e.id == app.engineId ? Icon(Icons.check_rounded, color: p.accent) : null,
              onTap: () => app.setEngine(e.id),
            ),
          heading('Приватность и безопасность'),
          toggleTile('blockTrackers', 'Блокировка трекеров и рекламы', 'Ограничивает известные аналитические скрипты', app.blockTrackers),
          toggleTile('doNotTrack', 'Заголовок Do Not Track', 'Запрос сайтам не отслеживать визиты', app.doNotTrack),
          toggleTile('blockThirdPartyCookies', 'Блокировать сторонние cookie', 'Защита от межсайтового трекинга', app.blockThirdPartyCookies),
          toggleTile('javascriptEnabled', 'Разрешить JavaScript', 'Включено для корректной работы сайтов', app.javascriptEnabled),
          toggleTile('blockPopups', 'Блокировать всплывающие окна', 'Запрещает автоматическое открытие окон', app.blockPopups),
          ListTile(
            leading: const Icon(Icons.delete_outline_rounded),
            title: Text('Очистить историю', style: TextStyle(color: p.text)),
            subtitle: Text('${app.history.length} записей', style: TextStyle(color: p.muted)),
            onTap: () {
              app.clearHistory();
              ScaffoldMessenger.of(context)
                  .showSnackBar(const SnackBar(content: Text('История очищена')));
            },
          ),
          heading('Производительность'),
          toggleTile('memorySaver', 'Экономия памяти', 'Оптимизация неактивных вкладок', app.memorySaver),
          toggleTile('preloadPages', 'Предзагрузка страниц', 'Ускоряет переходы по ссылкам', app.preloadPages),
          heading('Магазин Chrome'),
          ListTile(
            leading: const Icon(Icons.storefront_outlined),
            title: Text('Открыть Chrome Web Store', style: TextStyle(color: p.text)),
            subtitle: Text(
              'Для .crx расширений на Windows требуется CEF / Electron; в WebView поддерживается импорт тем manifest.json.',
              style: TextStyle(color: p.muted, fontSize: 12),
            ),
            onTap: () {
              Navigator.pop(context);
              app.open('https://chromewebstore.google.com/category/themes');
            },
          ),
          heading('Система'),
          ListTile(
            leading: const Icon(Icons.restore_rounded),
            title: Text('Сбросить настройки', style: TextStyle(color: p.text)),
            subtitle: Text('Вернёт стандартные закладки и параметры', style: TextStyle(color: p.muted)),
            onTap: () {
              app.resetSettings();
              ScaffoldMessenger.of(context)
                  .showSnackBar(const SnackBar(content: Text('Настройки сброшены')));
            },
          ),
          ListTile(
            leading: RazedMark(size: 36, palette: p),
            title: Text('Raze 1.0', style: TextStyle(color: p.text, fontWeight: FontWeight.w600)),
            subtitle: Text(
              'Минималистичный браузер для Windows и Android.\nFlutter + системный движок Chromium WebView.',
              style: TextStyle(color: p.muted),
            ),
            isThreeLine: true,
          ),
        ],
      ),
    );
  }
}
