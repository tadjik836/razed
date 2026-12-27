import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../app_state.dart';
import '../themes.dart';
import '../url_utils.dart';
import 'common.dart';
import 'profile.dart';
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

/// Выдвижная боковая панель слева в стиле Chrome (темы, закладки, история, загрузки, настройки).
Future<void> showBrowserMenu(BuildContext context, {int initialTab = 0}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Закрыть панель',
    barrierColor: Colors.black.withValues(alpha: 0.45),
    transitionDuration: const Duration(milliseconds: 240),
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      return Align(
        alignment: Alignment.centerLeft,
        child: _SidePanel(
          hostContext: context,
          initialTab: initialTab,
        ),
      );
    },
    transitionBuilder: (dialogContext, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
      return SlideTransition(
        position: Tween<Offset>(begin: const Offset(-1, 0), end: Offset.zero).animate(curved),
        child: child,
      );
    },
  );
}

class _SidePanel extends StatefulWidget {
  const _SidePanel({required this.hostContext, required this.initialTab});

  final BuildContext hostContext;
  final int initialTab;

  @override
  State<_SidePanel> createState() => _SidePanelState();
}

class _SidePanelState extends State<_SidePanel> {
  late int _tab = widget.initialTab.clamp(0, 4);
  final ScrollController _tabsScrollCtrl = ScrollController();

  @override
  void dispose() {
    _tabsScrollCtrl.dispose();
    super.dispose();
  }

  void _onTabsPointerSignal(PointerSignalEvent event) {
    if (event is PointerScrollEvent && _tabsScrollCtrl.hasClients) {
      final delta = event.scrollDelta.dy != 0
          ? event.scrollDelta.dy
          : event.scrollDelta.dx;
      final target = (_tabsScrollCtrl.offset + delta)
          .clamp(0.0, _tabsScrollCtrl.position.maxScrollExtent);
      if (target != _tabsScrollCtrl.offset) {
        _tabsScrollCtrl.jumpTo(target);
      }
    }
  }

  static const _tabs = <(IconData, String)>[
    (Icons.palette_outlined, 'Темы'),
    (Icons.star_outline_rounded, 'Закладки'),
    (Icons.history_rounded, 'История'),
    (Icons.download_rounded, 'Загрузки'),
    (Icons.tune_rounded, 'Настройки'),
  ];

  void _openPage(Widget page) {
    Navigator.of(context).pop();
    _push(widget.hostContext, page);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = app.palette;
    final width = math.min(350.0, MediaQuery.sizeOf(context).width * 0.9);
    final user = app.profile;

    return Material(
      color: p.surface,
      elevation: 16,
      borderRadius: const BorderRadius.horizontal(right: Radius.circular(20)),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: width,
        height: double.infinity,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Заголовок панели
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
                child: Row(
                  children: [
                    RazedMark(size: 28, palette: p),
                    const SizedBox(width: 10),
                    Text(
                      'Raze',
                      style: TextStyle(
                        color: p.text,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const Spacer(),
                    if (user != null)
                      InkWell(
                        onTap: () => _openPage(const ProfileScreen()),
                        borderRadius: BorderRadius.circular(99),
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: ProfileAvatar(index: user.avatarIndex, size: 26),
                        ),
                      ),
                    IconButton(
                      icon: Icon(Icons.close_rounded, color: p.muted),
                      tooltip: 'Закрыть',
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              // Вкладки переключения разделов панели
              SizedBox(
                height: 40,
                child: Listener(
                  onPointerSignal: _onTabsPointerSignal,
                  child: Scrollbar(
                    controller: _tabsScrollCtrl,
                    thumbVisibility: true,
                    interactive: true,
                    thickness: 3,
                    radius: const Radius.circular(99),
                    child: ListView.separated(
                      controller: _tabsScrollCtrl,
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(8, 0, 8, 7),
                      itemCount: _tabs.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 4),
                      itemBuilder: (context, i) {
                        final (icon, label) = _tabs[i];
                        final selected = i == _tab;
                        final badge = i == 3 && app.activeDownloadsCount > 0
                            ? ' (${app.activeDownloadsCount})'
                            : '';
                        return Material(
                          color: selected ? p.accent : p.surfaceHigh,
                          borderRadius: BorderRadius.circular(9),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(9),
                            onTap: () => setState(() => _tab = i),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    icon,
                                    size: 13.5,
                                    color: selected ? p.onAccent : p.muted,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '$label$badge',
                                    maxLines: 1,
                                    style: TextStyle(
                                      color: selected ? p.onAccent : p.text,
                                      fontSize: 11.5,
                                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                                      height: 1.1,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
              Divider(height: 16, color: p.muted.withValues(alpha: 0.16)),
              Expanded(
                child: switch (_tab) {
                  0 => _ThemesSection(onOpenPage: _openPage),
                  1 => _BookmarksSection(onClose: () => Navigator.of(context).pop()),
                  2 => _HistorySection(onClose: () => Navigator.of(context).pop()),
                  3 => _DownloadsSection(),
                  _ => _QuickSettingsSection(onOpenPage: _openPage),
                },
              ),
              // Нижняя быстрая строка
              Divider(height: 1, color: p.muted.withValues(alpha: 0.16)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Row(
                  children: [
                    TextButton.icon(
                      onPressed: () {
                        app.newTab();
                        Navigator.of(context).pop();
                      },
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Новая вкладка'),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: Icon(Icons.open_in_full_rounded, size: 18, color: p.muted),
                      tooltip: 'Открыть на весь экран',
                      onPressed: () {
                        switch (_tab) {
                          case 1:
                            _openPage(const BookmarksPage());
                          case 2:
                            _openPage(const HistoryPage());
                          case 3:
                            _openPage(const DownloadsPage());
                          default:
                            _openPage(const SettingsPage());
                        }
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ThemesSection extends StatelessWidget {
  const _ThemesSection({required this.onOpenPage});

  final ValueChanged<Widget> onOpenPage;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = app.palette;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      children: [
        Text(
          'Активная: ${p.name}',
          style: TextStyle(color: p.muted, fontSize: 12.5, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        const ThemePicker(),
        const SizedBox(height: 16),
        FilledButton.tonalIcon(
          onPressed: () => _showCustomThemeDialog(context),
          icon: const Icon(Icons.palette_outlined, size: 18),
          label: const Text('Создать свою тему'),
        ),
        const SizedBox(height: 8),
        FilledButton.tonalIcon(
          onPressed: () => _showChromeThemeImportDialog(context),
          icon: const Icon(Icons.download_rounded, size: 18),
          label: const Text('Импорт темы Chrome (JSON)'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () {
            Navigator.of(context).pop();
            app.open('https://chromewebstore.google.com/category/themes');
          },
          icon: const Icon(Icons.storefront_outlined, size: 18),
          label: const Text('Магазин тем Chrome'),
        ),
      ],
    );
  }
}

class _BookmarksSection extends StatelessWidget {
  const _BookmarksSection({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = app.palette;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 8, 4),
          child: Row(
            children: [
              Text('Закладки (${app.bookmarks.length})',
                  style: TextStyle(color: p.muted, fontSize: 12.5, fontWeight: FontWeight.w600)),
              const Spacer(),
              TextButton.icon(
                onPressed: () => showAddBookmarkDialog(context),
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text('Добавить'),
              ),
            ],
          ),
        ),
        Expanded(
          child: app.bookmarks.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text('Закладок пока нет.', style: TextStyle(color: p.muted)),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  itemCount: app.bookmarks.length,
                  itemBuilder: (context, i) {
                    final e = app.bookmarks[i];
                    return ListTile(
                      dense: true,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      leading: SiteBadge(url: e.url, size: 26),
                      title: Text(
                        e.title.isEmpty ? displayHost(e.url) : e.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: p.text),
                      ),
                      subtitle: Text(
                        prettyUrl(e.url),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: p.muted, fontSize: 11.5),
                      ),
                      trailing: IconButton(
                        icon: Icon(Icons.close_rounded, color: p.muted, size: 18),
                        onPressed: () => app.removeBookmark(e),
                      ),
                      onTap: () {
                        onClose();
                        app.open(e.url);
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _HistorySection extends StatelessWidget {
  const _HistorySection({required this.onClose});

  final VoidCallback onClose;

  String _time(DateTime t) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(t.day)}.${two(t.month)} ${two(t.hour)}:${two(t.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = app.palette;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 8, 4),
          child: Row(
            children: [
              Text('История (${app.history.length})',
                  style: TextStyle(color: p.muted, fontSize: 12.5, fontWeight: FontWeight.w600)),
              const Spacer(),
              if (app.history.isNotEmpty)
                TextButton(onPressed: app.clearHistory, child: const Text('Очистить')),
            ],
          ),
        ),
        Expanded(
          child: app.history.isEmpty
              ? Center(child: Text('История пуста.', style: TextStyle(color: p.muted)))
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  itemCount: app.history.length,
                  itemBuilder: (context, i) {
                    final e = app.history[i];
                    return ListTile(
                      dense: true,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      leading: SiteBadge(url: e.url, size: 26),
                      title: Text(
                        e.title.isEmpty ? displayHost(e.url) : e.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: p.text),
                      ),
                      subtitle: Text(
                        '${_time(e.time)} · ${displayHost(e.url)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: p.muted, fontSize: 11.5),
                      ),
                      trailing: IconButton(
                        icon: Icon(Icons.close_rounded, color: p.muted, size: 18),
                        onPressed: () => app.removeHistory(e),
                      ),
                      onTap: () {
                        onClose();
                        app.open(e.url);
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }
}

String _formatBytes(int bytes) {
  if (bytes < 0) return '—';
  if (bytes < 1024) return '$bytes Б';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} КБ';
  if (bytes < 1024 * 1024 * 1024) return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} МБ';
  return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} ГБ';
}

class _DownloadsSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = app.palette;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 8, 4),
          child: Row(
            children: [
              Text('Загрузки (${app.downloads.length})',
                  style: TextStyle(color: p.muted, fontSize: 12.5, fontWeight: FontWeight.w600)),
              const Spacer(),
              if (app.downloads.isNotEmpty)
                TextButton(onPressed: app.clearDownloads, child: const Text('Очистить')),
            ],
          ),
        ),
        Expanded(
          child: app.downloads.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Загрузок пока нет.\nСкачанные файлы появятся здесь и в папке «Загрузки».',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: p.muted),
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  itemCount: app.downloads.length,
                  itemBuilder: (context, i) => _DownloadTile(item: app.downloads[i]),
                ),
        ),
      ],
    );
  }
}

class _DownloadTile extends StatelessWidget {
  const _DownloadTile({required this.item});

  final DownloadItem item;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = app.palette;

    final statusText = switch (item.status) {
      DownloadStatus.downloading =>
        item.totalBytes > 0
            ? '${_formatBytes(item.receivedBytes)} / ${_formatBytes(item.totalBytes)}'
            : 'Скачивание · ${_formatBytes(item.receivedBytes)}',
      DownloadStatus.completed => 'Готово · ${_formatBytes(item.receivedBytes)}',
      DownloadStatus.canceled => 'Отменено',
      DownloadStatus.failed => 'Ошибка загрузки',
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: p.surfaceHigh,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                switch (item.status) {
                  DownloadStatus.downloading => Icons.downloading_rounded,
                  DownloadStatus.completed => Icons.insert_drive_file_outlined,
                  DownloadStatus.canceled => Icons.cancel_outlined,
                  DownloadStatus.failed => Icons.error_outline_rounded,
                },
                size: 20,
                color: item.status == DownloadStatus.failed ? const Color(0xFFE5484D) : p.accent,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  item.fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: p.text, fontWeight: FontWeight.w600, fontSize: 13),
                ),
              ),
              IconButton(
                icon: Icon(
                  item.status == DownloadStatus.downloading
                      ? Icons.stop_rounded
                      : Icons.close_rounded,
                  size: 18,
                  color: p.muted,
                ),
                tooltip: item.status == DownloadStatus.downloading ? 'Отменить' : 'Удалить из списка',
                visualDensity: VisualDensity.compact,
                onPressed: () {
                  if (item.status == DownloadStatus.downloading) {
                    app.cancelDownload(item);
                  } else {
                    app.removeDownload(item);
                  }
                },
              ),
            ],
          ),
          Text(statusText, style: TextStyle(color: p.muted, fontSize: 11.5)),
          if (item.status == DownloadStatus.downloading) ...[
            const SizedBox(height: 6),
            LinearProgressIndicator(
              value: item.progress,
              minHeight: 3,
              color: p.accent,
              backgroundColor: p.background,
            ),
          ],
          if (item.status == DownloadStatus.completed) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              children: [
                TextButton.icon(
                  style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                  onPressed: () => app.openDownload(item),
                  icon: const Icon(Icons.open_in_new_rounded, size: 15),
                  label: const Text('Открыть'),
                ),
                TextButton.icon(
                  style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                  onPressed: () => app.showDownloadInFolder(item),
                  icon: const Icon(Icons.folder_open_rounded, size: 15),
                  label: const Text('Показать в папке'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _QuickSettingsSection extends StatelessWidget {
  const _QuickSettingsSection({required this.onOpenPage});

  final ValueChanged<Widget> onOpenPage;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = app.palette;
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      children: [
        SwitchListTile(
          dense: true,
          title: Text('Блокировка трекеров', style: TextStyle(color: p.text)),
          value: app.blockTrackers,
          onChanged: (v) => app.updateBool('blockTrackers', v),
        ),
        SwitchListTile(
          dense: true,
          title: Text('Блокировать всплывающие окна', style: TextStyle(color: p.text)),
          value: app.blockPopups,
          onChanged: (v) => app.updateBool('blockPopups', v),
        ),
        SwitchListTile(
          dense: true,
          title: Text('Экономия памяти', style: TextStyle(color: p.text)),
          value: app.memorySaver,
          onChanged: (v) => app.updateBool('memorySaver', v),
        ),
        const SizedBox(height: 6),
        ListTile(
          leading: Icon(Icons.tune_rounded, color: p.accent),
          title: Text('Все настройки', style: TextStyle(color: p.text, fontWeight: FontWeight.w600)),
          trailing: Icon(Icons.chevron_right_rounded, color: p.muted),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          onTap: () => onOpenPage(const SettingsPage()),
        ),
        ListTile(
          leading: Icon(Icons.account_circle_outlined, color: p.text),
          title: Text(app.profile == null ? 'Войти в профиль' : app.profile!.name,
              style: TextStyle(color: p.text)),
          subtitle: app.profile == null ? null : Text(app.profile!.email, style: TextStyle(color: p.muted, fontSize: 12)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          onTap: () => onOpenPage(const ProfileScreen()),
        ),
        ListTile(
          leading: Icon(Icons.storefront_outlined, color: p.text),
          title: Text('Магазин Chrome', style: TextStyle(color: p.text)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          onTap: () {
            Navigator.of(context).pop();
            app.open('https://chromewebstore.google.com/category/themes');
          },
        ),
        const Divider(),
        ListTile(
          leading: RazedMark(size: 32, palette: p),
          title: Text('Raze 1.0', style: TextStyle(color: p.text, fontWeight: FontWeight.w700)),
          subtitle: Text('Flutter + Chromium WebView', style: TextStyle(color: p.muted, fontSize: 12)),
        ),
      ],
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
            width: 88,
            height: 58,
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
                  height: 9,
                  decoration: BoxDecoration(color: p.surfaceHigh, borderRadius: BorderRadius.circular(5)),
                ),
                const Spacer(),
                Row(
                  children: [
                    Container(
                      width: 13,
                      height: 13,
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

class DownloadsPage extends StatelessWidget {
  const DownloadsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = app.palette;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Загрузки', style: TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          if (app.downloads.isNotEmpty)
            TextButton(onPressed: app.clearDownloads, child: const Text('Очистить')),
        ],
      ),
      body: app.downloads.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  'Загрузок пока нет.\nСкачанные файлы появятся здесь и в папке «Загрузки».',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: p.muted),
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: app.downloads.length,
              itemBuilder: (context, i) => _DownloadTile(item: app.downloads[i]),
            ),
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
              } catch (_) {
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
