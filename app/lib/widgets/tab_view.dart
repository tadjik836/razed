import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

import '../app_state.dart';
import 'common.dart';
import 'menu.dart';

/// Содержимое вкладки: стартовая страница Raze или веб-страница.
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
        javaScriptEnabled: app.javascriptEnabled,
        javaScriptCanOpenWindowsAutomatically: !app.blockPopups,
        thirdPartyCookiesEnabled: !app.blockThirdPartyCookies,
        cacheEnabled: true,
        useOnDownloadStart: true,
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
        if (!_allowedSchemes.contains(scheme)) return NavigationActionPolicy.CANCEL;
        return NavigationActionPolicy.ALLOW;
      },
      onDownloadStartRequest: (controller, request) async {
        final url = request.url.toString();
        final item = await app.startDownload(
          url: url,
          suggestedFilename: request.suggestedFilename,
          userAgent: request.userAgent,
        );
        if (!context.mounted) return;
        final messenger = ScaffoldMessenger.of(context);
        if (item == null) {
          messenger.showSnackBar(
            const SnackBar(content: Text('Не удалось начать загрузку этого адреса')),
          );
          return;
        }
        messenger.showSnackBar(
          SnackBar(
            content: Text('Скачивание: ${item.fileName}'),
            action: SnackBarAction(
              label: 'Загрузки',
              onPressed: () => showBrowserMenu(context, initialTab: 3),
            ),
          ),
        );
      },
      onLoadStart: (controller, url) {
        if (url != null) tab.url = url.toString();
        tab.progress = 0.05;
        app.tabChanged(progress: 0.05);
      },
      onProgressChanged: (controller, progress) {
        final p = progress / 100;
        tab.progress = p;
        app.tabChanged(progress: p);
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
        app.tabChanged(progress: 1);
      },
      onReceivedError: (controller, request, error) {
        if (request.isForMainFrame ?? false) {
          tab.progress = 1;
          app.tabChanged(progress: 1);
        }
      },
    );
  }
}

Future<void> showAddBookmarkDialog(BuildContext context) async {
  final app = AppScope.read(context);
  final p = app.palette;
  final titleCtrl = TextEditingController();
  final urlCtrl = TextEditingController();

  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: p.surface,
      title: Text('Новая закладка', style: TextStyle(color: p.text)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: titleCtrl,
            style: TextStyle(color: p.text),
            decoration: InputDecoration(
              labelText: 'Название',
              labelStyle: TextStyle(color: p.muted),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: urlCtrl,
            autofocus: true,
            keyboardType: TextInputType.url,
            style: TextStyle(color: p.text),
            decoration: InputDecoration(
              labelText: 'Адрес сайта (например, github.com)',
              labelStyle: TextStyle(color: p.muted),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
        FilledButton(
          onPressed: () {
            if (urlCtrl.text.trim().isNotEmpty) {
              app.addBookmark(titleCtrl.text, urlCtrl.text);
              Navigator.pop(ctx);
            }
          },
          child: const Text('Добавить'),
        ),
      ],
    ),
  );
  titleCtrl.dispose();
  urlCtrl.dispose();
}

/// Стартовая страница: логотип Raze, строка поиска и редактируемые закладки.
class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = app.palette;

    return ColoredBox(
      color: p.background,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 580),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                RazedMark(size: 64, palette: p),
                const SizedBox(height: 16),
                Text(
                  'Raze',
                  style: TextStyle(
                    color: p.text,
                    fontSize: 42,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1.6,
                    height: 1,
                  ),
                ),
                const SizedBox(height: 28),
                TextField(
                  controller: _search,
                  textInputAction: TextInputAction.search,
                  style: TextStyle(color: p.text, fontSize: 16),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: p.surface,
                    hintText: 'Поиск в ${app.engine.name} или адрес',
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
                const SizedBox(height: 30),
                Wrap(
                  spacing: 14,
                  runSpacing: 16,
                  alignment: WrapAlignment.center,
                  children: [
                    for (final b in app.bookmarks)
                      _Shortcut(
                        title: b.title,
                        url: b.url,
                        onTap: () => app.open(b.url),
                        onRemove: () => app.removeBookmark(b),
                      ),
                    _AddShortcut(onTap: () => showAddBookmarkDialog(context)),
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
  const _Shortcut({
    required this.title,
    required this.url,
    required this.onTap,
    required this.onRemove,
  });

  final String title;
  final String url;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).palette;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        InkWell(
          onTap: onTap,
          onLongPress: onRemove,
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            width: 78,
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
        ),
        Positioned(
          right: 2,
          top: 0,
          child: InkWell(
            onTap: onRemove,
            borderRadius: BorderRadius.circular(99),
            child: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: p.surfaceHigh,
                shape: BoxShape.circle,
                border: Border.all(color: p.muted.withValues(alpha: 0.25)),
              ),
              child: Icon(Icons.close_rounded, size: 12, color: p.muted),
            ),
          ),
        ),
      ],
    );
  }
}

class _AddShortcut extends StatelessWidget {
  const _AddShortcut({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).palette;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        width: 78,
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
                  border: Border.all(color: p.muted.withValues(alpha: 0.28)),
                ),
                child: Icon(Icons.add_rounded, color: p.muted, size: 24),
              ),
              const SizedBox(height: 8),
              Text(
                'Добавить',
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
