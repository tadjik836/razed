import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

import '../app_state.dart';
import 'common.dart';

/// Содержимое вкладки: стартовая страница Razed или веб-страница.
class TabView extends StatelessWidget {
  const TabView({super.key, required this.tab});

  final BrowserTab tab;

  @override
  Widget build(BuildContext context) {
    if (tab.isHome) return const HomeView();
    return _WebPage(tab: tab);
  }
}

const _allowedSchemes = {'http', 'https', 'about', 'data', 'blob', 'javascript', 'file'};

class _WebPage extends StatelessWidget {
  const _WebPage({required this.tab});

  final BrowserTab tab;

  Future<void> _syncNavigation(InAppWebViewController c) async {
    tab.canGoBack = await c.canGoBack();
    tab.canGoForward = await c.canGoForward();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.read(context);

    return InAppWebView(
      initialUrlRequest: URLRequest(url: WebUri(tab.url!)),
      initialSettings: InAppWebViewSettings(
        isInspectable: kDebugMode,
        javaScriptEnabled: true,
        mediaPlaybackRequiresUserGesture: false,
        allowsInlineMediaPlayback: true,
        supportZoom: true,
        builtInZoomControls: true,
        displayZoomControls: false,
        useShouldOverrideUrlLoading: true,
      ),
      onWebViewCreated: (controller) => tab.controller = controller,
      shouldOverrideUrlLoading: (controller, action) async {
        final scheme = action.request.url?.scheme.toLowerCase() ?? 'https';
        // intent://, market:// и т.п. — не страницы, их не открываем
        if (!_allowedSchemes.contains(scheme)) return NavigationActionPolicy.CANCEL;
        return NavigationActionPolicy.ALLOW;
      },
      onLoadStart: (controller, url) {
        if (url != null) tab.url = url.toString();
        tab.progress = 0.05;
        app.tabChanged();
      },
      onProgressChanged: (controller, progress) {
        tab.progress = progress / 100;
        app.tabChanged();
      },
      onTitleChanged: (controller, title) {
        tab.title = title ?? '';
        app.tabChanged();
      },
      onUpdateVisitedHistory: (controller, url, isReload) async {
        if (url != null) tab.url = url.toString();
        await _syncNavigation(controller);
        app.tabChanged();
      },
      onLoadStop: (controller, url) async {
        tab.progress = 1;
        await _syncNavigation(controller);
        if (url != null) app.addHistory(tab.label, url.toString());
        app.tabChanged();
      },
      onReceivedError: (controller, request, error) {
        if (request.isForMainFrame ?? false) {
          tab.progress = 1;
          app.tabChanged();
        }
      },
    );
  }
}

/// Стартовая страница: логотип, строка поиска и быстрые ссылки.
class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  final _search = TextEditingController();

  static const _defaults = [
    ('Википедия', 'https://ru.wikipedia.org'),
    ('YouTube', 'https://www.youtube.com'),
    ('GitHub', 'https://github.com'),
    ('Яндекс', 'https://ya.ru'),
    ('Хабр', 'https://habr.com'),
    ('Переводчик', 'https://translate.google.com'),
  ];

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = app.palette;
    final tiles = app.bookmarks.isNotEmpty
        ? app.bookmarks.take(8).map((b) => (b.title, b.url)).toList()
        : _defaults;

    return ColoredBox(
      color: p.background,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                RazedMark(size: 60, palette: p),
                const SizedBox(height: 18),
                Text(
                  'Razed',
                  style: TextStyle(
                    color: p.text,
                    fontSize: 42,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1.6,
                    height: 1,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Ничего лишнего. Только интернет.',
                  style: TextStyle(color: p.muted, fontSize: 14),
                ),
                const SizedBox(height: 30),
                TextField(
                  controller: _search,
                  textInputAction: TextInputAction.search,
                  style: TextStyle(color: p.text, fontSize: 16),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: p.surface,
                    hintText: 'Что ищем?',
                    hintStyle: TextStyle(color: p.muted),
                    prefixIcon: Icon(Icons.search_rounded, color: p.muted),
                    contentPadding: const EdgeInsets.symmetric(vertical: 18),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: BorderSide(color: p.muted.withValues(alpha: 0.14)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: BorderSide(color: p.accent, width: 1.5),
                    ),
                  ),
                  onSubmitted: app.open,
                ),
                const SizedBox(height: 34),
                Wrap(
                  spacing: 18,
                  runSpacing: 20,
                  alignment: WrapAlignment.center,
                  children: [
                    for (final (title, url) in tiles)
                      _Shortcut(title: title, url: url, onTap: () => app.open(url)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Shortcut extends StatelessWidget {
  const _Shortcut({required this.title, required this.url, required this.onTap});

  final String title;
  final String url;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).palette;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        width: 76,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              Container(
                width: 54,
                height: 54,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: p.muted.withValues(alpha: 0.12)),
                ),
                child: SiteBadge(url: url, size: 26),
              ),
              const SizedBox(height: 8),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: p.muted, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
