import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_state.dart';
import 'widgets/address_bar.dart';
import 'widgets/common.dart';
import 'widgets/menu.dart';
import 'widgets/profile.dart';
import 'widgets/tab_strip.dart';
import 'widgets/tab_view.dart';

/// Главный экран Raze. На широком окне (Windows) — вкладки и управление окном сверху,
/// аватар профиля и кнопка меню (≡) справа, выезжающая панель справа.
class BrowserScreen extends StatelessWidget {
  const BrowserScreen({super.key});

  static const wideBreakpoint = 720.0;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = app.palette;

    final overlay = (p.isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
        .copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: p.surface,
      systemNavigationBarIconBrightness: p.isDark ? Brightness.light : Brightness.dark,
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) async {
          if (didPop) return;
          final handled = await app.goBack();
          if (!handled) SystemNavigator.pop();
        },
        child: CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.keyT, control: true): () => app.newTab(),
            const SingleActivator(LogicalKeyboardKey.keyW, control: true): app.closeCurrentTab,
            const SingleActivator(LogicalKeyboardKey.keyL, control: true): () =>
                app.addressFocus.requestFocus(),
            const SingleActivator(LogicalKeyboardKey.f5): app.reloadOrStop,
            const SingleActivator(LogicalKeyboardKey.keyR, control: true): app.reloadOrStop,
            const SingleActivator(LogicalKeyboardKey.arrowLeft, alt: true): () => app.goBack(),
            const SingleActivator(LogicalKeyboardKey.arrowRight, alt: true): () => app.goForward(),
            const SingleActivator(LogicalKeyboardKey.tab, control: true): () =>
                app.selectTab((app.current + 1) % app.tabs.length),
          },
          child: Focus(
            autofocus: true,
            child: Scaffold(
              backgroundColor: p.background,
              body: SafeArea(
                bottom: false,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >= wideBreakpoint;
                    return Column(
                      children: [
                        if (wide) const TabStrip(),
                        _Toolbar(wide: wide),
                        _ProgressLine(tab: app.tab),
                        Expanded(
                          child: IndexedStack(
                            index: app.current,
                            children: [
                              for (final t in app.tabs) TabView(key: ValueKey(t.id), tab: t),
                            ],
                          ),
                        ),
                        if (!wide) const _BottomBar(),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Toolbar extends StatelessWidget {
  const _Toolbar({required this.wide});

  final bool wide;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final tab = app.tab;
    final p = app.palette;

    return Container(
      color: p.surface,
      padding: EdgeInsets.fromLTRB(wide ? 8 : 8, 8, wide ? 8 : 6, 8),
      child: Row(
        children: [
          if (wide) ...[
            ToolButton(
              icon: Icons.arrow_back_rounded,
              tooltip: 'Назад (Alt+←)',
              onPressed: tab.isHome ? null : () => app.goBack(),
            ),
            ToolButton(
              icon: Icons.arrow_forward_rounded,
              tooltip: 'Вперёд (Alt+→)',
              onPressed: tab.canGoForward ? () => app.goForward() : null,
            ),
            ToolButton(
              icon: tab.isLoading ? Icons.close_rounded : Icons.refresh_rounded,
              tooltip: tab.isLoading ? 'Остановить' : 'Обновить (F5)',
              onPressed: tab.isHome ? null : app.reloadOrStop,
            ),
            ToolButton(
              icon: Icons.home_outlined,
              tooltip: 'Стартовая страница',
              onPressed: tab.isHome ? null : app.goHome,
            ),
            const SizedBox(width: 6),
          ],
          Expanded(child: AddressBar(tab: tab)),
          const SizedBox(width: 4),
          if (!tab.isHome)
            ToolButton(
              icon: app.isBookmarked(tab.url) ? Icons.star_rounded : Icons.star_outline_rounded,
              tooltip: app.isBookmarked(tab.url) ? 'Убрать из закладок' : 'В закладки',
              color: app.isBookmarked(tab.url) ? p.accent : null,
              onPressed: () => app.toggleBookmark(tab),
            ),
          if (!wide && !tab.isHome)
            ToolButton(
              icon: tab.isLoading ? Icons.close_rounded : Icons.refresh_rounded,
              tooltip: tab.isLoading ? 'Остановить' : 'Обновить',
              onPressed: app.reloadOrStop,
            ),
          if (app.activeDownloadsCount > 0)
            ToolButton(
              icon: Icons.downloading_rounded,
              tooltip: 'Идут загрузки: ${app.activeDownloadsCount}',
              color: p.accent,
              onPressed: () => showBrowserMenu(context, initialTab: 3),
            ),
          const ProfileButton(showName: false),
          if (wide)
            ToolButton(
              icon: Icons.menu_rounded,
              tooltip: 'Меню (темы, закладки, история, загрузки)',
              onPressed: () => showBrowserMenu(context),
            ),
        ],
      ),
    );
  }
}

class _ProgressLine extends StatelessWidget {
  const _ProgressLine({required this.tab});

  final BrowserTab tab;

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).palette;
    return SizedBox(
      height: 2,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 250),
        opacity: tab.isLoading ? 1 : 0,
        child: LinearProgressIndicator(
          value: tab.progress <= 0 ? null : tab.progress,
          minHeight: 2,
          color: p.accent,
          backgroundColor: Colors.transparent,
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar();

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final tab = app.tab;
    final p = app.palette;

    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(top: BorderSide(color: p.muted.withValues(alpha: 0.12))),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              ToolButton(
                icon: Icons.arrow_back_rounded,
                tooltip: 'Назад',
                onPressed: tab.isHome ? null : () => app.goBack(),
              ),
              ToolButton(
                icon: Icons.arrow_forward_rounded,
                tooltip: 'Вперёд',
                onPressed: tab.canGoForward ? () => app.goForward() : null,
              ),
              ToolButton(
                icon: Icons.home_outlined,
                tooltip: 'Стартовая страница',
                onPressed: tab.isHome ? null : app.goHome,
              ),
              TabCounterButton(count: app.tabs.length, onPressed: () => showTabsSheet(context)),
              ToolButton(
                icon: Icons.menu_rounded,
                tooltip: 'Меню и панель',
                onPressed: () => showBrowserMenu(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
