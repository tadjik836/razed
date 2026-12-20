import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'themes.dart';
import 'url_utils.dart';

/// Запись закладки или истории.
class SiteEntry {
  SiteEntry({required this.title, required this.url, DateTime? time})
      : time = time ?? DateTime.now();

  final String title;
  final String url;
  final DateTime time;

  Map<String, dynamic> toJson() => {
        'title': title,
        'url': url,
        'time': time.millisecondsSinceEpoch,
      };

  factory SiteEntry.fromJson(Map<String, dynamic> json) => SiteEntry(
        title: (json['title'] as String?) ?? '',
        url: json['url'] as String,
        time: DateTime.fromMillisecondsSinceEpoch((json['time'] as int?) ?? 0),
      );
}

/// Одна вкладка. Если [url] равен null — показывается стартовая страница Razed.
class BrowserTab {
  BrowserTab({this.url}) : id = _nextId++;

  static int _nextId = 0;

  final int id;
  String? url;
  String title = '';
  double progress = 1;
  bool canGoBack = false;
  bool canGoForward = false;
  InAppWebViewController? controller;

  bool get isHome => url == null;
  bool get isLoading => !isHome && progress < 1;

  String get label {
    if (isHome) return 'Новая вкладка';
    if (title.trim().isNotEmpty) return title.trim();
    return displayHost(url!);
  }
}

/// Всё состояние браузера: вкладки, тема, поисковик, закладки и история.
class AppState extends ChangeNotifier {
  SharedPreferences? _prefs;

  String themeId = 'graphite';
  String engineId = 'google';
  List<SiteEntry> bookmarks = [];
  List<SiteEntry> history = [];

  final List<BrowserTab> tabs = [BrowserTab()];
  int current = 0;

  /// Фокус адресной строки (Ctrl+L на Windows).
  final FocusNode addressFocus = FocusNode(debugLabel: 'address');

  RazedPalette get palette => paletteById(themeId);
  SearchEngine get engine => engineById(engineId);
  BrowserTab get tab => tabs[current];

  Future<void> load() async {
    try {
      _prefs = await SharedPreferences.getInstance();
    } catch (_) {
      return; // без хранилища браузер всё равно работает
    }
    themeId = _prefs!.getString('theme') ?? themeId;
    engineId = _prefs!.getString('engine') ?? engineId;
    bookmarks = _readList('bookmarks');
    history = _readList('history');
  }

  List<SiteEntry> _readList(String key) {
    final raw = _prefs?.getString(key);
    if (raw == null) return [];
    try {
      return (jsonDecode(raw) as List)
          .map((e) => SiteEntry.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  void _writeList(String key, List<SiteEntry> list) {
    _prefs?.setString(key, jsonEncode(list.map((e) => e.toJson()).toList()));
  }

  // ───────── Настройки ─────────

  void setTheme(String id) {
    themeId = id;
    _prefs?.setString('theme', id);
    notifyListeners();
  }

  void setEngine(String id) {
    engineId = id;
    _prefs?.setString('engine', id);
    notifyListeners();
  }

  // ───────── Вкладки ─────────

  void newTab({String? url}) {
    tabs.add(BrowserTab(url: url == null ? null : resolveInput(url, engine)));
    current = tabs.length - 1;
    notifyListeners();
  }

  void selectTab(int index) {
    if (index < 0 || index >= tabs.length) return;
    current = index;
    notifyListeners();
  }

  void closeTab(int index) {
    if (index < 0 || index >= tabs.length) return;
    if (tabs.length == 1) {
      tabs[0] = BrowserTab();
      current = 0;
    } else {
      tabs.removeAt(index);
      if (index < current || current >= tabs.length) current--;
      if (current < 0) current = 0;
    }
    notifyListeners();
  }

  void closeCurrentTab() => closeTab(current);

  /// Вызывается из WebView, когда у вкладки поменялся заголовок, адрес или прогресс.
  void tabChanged() => notifyListeners();

  // ───────── Навигация ─────────

  void open(String input) {
    final url = resolveInput(input, engine);
    if (url.isEmpty) return;
    final t = tab;
    if (!t.isHome && t.controller != null) {
      t.controller!.loadUrl(urlRequest: URLRequest(url: WebUri(url)));
    } else {
      t.url = url;
      t.title = '';
      t.progress = 0;
    }
    notifyListeners();
  }

  /// Назад по истории вкладки; с первой страницы — на стартовую.
  /// Возвращает false, если идти назад уже некуда.
  Future<bool> goBack() async {
    final t = tab;
    if (t.isHome) return false;
    final c = t.controller;
    if (c != null && await c.canGoBack()) {
      await c.goBack();
    } else {
      goHome();
    }
    return true;
  }

  Future<void> goForward() async {
    final c = tab.controller;
    if (c != null && await c.canGoForward()) await c.goForward();
  }

  void reloadOrStop() {
    final t = tab;
    final c = t.controller;
    if (c == null) return;
    if (t.isLoading) {
      c.stopLoading();
      t.progress = 1;
      notifyListeners();
    } else {
      c.reload();
    }
  }

  void goHome() {
    final t = tab;
    t.url = null;
    t.title = '';
    t.progress = 1;
    t.canGoBack = false;
    t.canGoForward = false;
    t.controller = null;
    notifyListeners();
  }

  // ───────── Закладки и история ─────────

  bool isBookmarked(String? url) =>
      url != null && bookmarks.any((b) => b.url == url);

  void toggleBookmark(BrowserTab t) {
    final url = t.url;
    if (url == null) return;
    if (isBookmarked(url)) {
      bookmarks.removeWhere((b) => b.url == url);
    } else {
      bookmarks.insert(0, SiteEntry(title: t.label, url: url));
    }
    _writeList('bookmarks', bookmarks);
    notifyListeners();
  }

  void removeBookmark(SiteEntry entry) {
    bookmarks.remove(entry);
    _writeList('bookmarks', bookmarks);
    notifyListeners();
  }

  void addHistory(String title, String url) {
    if (!url.startsWith('http')) return;
    if (history.isNotEmpty && history.first.url == url) {
      history[0] = SiteEntry(title: title, url: url);
    } else {
      history.insert(0, SiteEntry(title: title, url: url));
      if (history.length > 500) history.removeRange(500, history.length);
    }
    _writeList('history', history);
  }

  void removeHistory(SiteEntry entry) {
    history.remove(entry);
    _writeList('history', history);
    notifyListeners();
  }

  void clearHistory() {
    history.clear();
    _writeList('history', history);
    notifyListeners();
  }
}

/// Даёт любому виджету доступ к [AppState] и перерисовывает его при изменениях.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
      : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  static AppState read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
