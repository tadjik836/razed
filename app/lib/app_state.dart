import 'dart:async';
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

final defaultBookmarks = <SiteEntry>[
  SiteEntry(title: 'Википедия', url: 'https://ru.wikipedia.org'),
  SiteEntry(title: 'YouTube', url: 'https://www.youtube.com'),
  SiteEntry(title: 'GitHub', url: 'https://github.com'),
  SiteEntry(title: 'Яндекс', url: 'https://ya.ru'),
  SiteEntry(title: 'Хабр', url: 'https://habr.com'),
  SiteEntry(title: 'Переводчик', url: 'https://translate.google.com'),
];

/// Одна вкладка. Если [url] равен null — показывается стартовая страница Raze.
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

/// Всё состояние браузера Raze: вкладки, свои темы, поисковик, закладки,
/// история и расширенные настройки в стиле Chrome.
class AppState extends ChangeNotifier {
  SharedPreferences? _prefs;
  Timer? _historySaveTimer;
  double _lastReportedProgress = 1;

  String themeId = 'graphite';
  String engineId = 'google';
  String customSearchUrl = 'https://search.brave.com/search?q=%s';

  bool showBookmarksBar = true;
  bool javascriptEnabled = true;
  bool blockPopups = true;
  bool doNotTrack = true;
  bool blockTrackers = true;
  bool blockThirdPartyCookies = true;
  bool memorySaver = true;
  bool preloadPages = false;

  List<RazedPalette> customThemes = [];
  List<SiteEntry> bookmarks = List<SiteEntry>.of(defaultBookmarks);
  List<SiteEntry> history = [];

  final List<BrowserTab> tabs = [BrowserTab()];
  int current = 0;

  /// Фокус адресной строки (Ctrl+L на Windows).
  final FocusNode addressFocus = FocusNode(debugLabel: 'address');

  List<RazedPalette> get allPalettes => [...razedPalettes, ...customThemes];
  RazedPalette get palette => paletteById(themeId, allPalettes);

  SearchEngine get engine {
    if (engineId == 'custom' && customSearchUrl.contains('%s')) {
      return SearchEngine('custom', 'Свой поиск', customSearchUrl);
    }
    return engineById(engineId);
  }

  BrowserTab get tab => tabs[current];

  Future<void> load() async {
    try {
      _prefs = await SharedPreferences.getInstance();
    } catch (_) {
      return; // без хранилища браузер всё равно работает
    }
    themeId = _prefs!.getString('theme') ?? themeId;
    engineId = _prefs!.getString('engine') ?? engineId;
    customSearchUrl = _prefs!.getString('customSearchUrl') ?? customSearchUrl;
    showBookmarksBar = _prefs!.getBool('showBookmarksBar') ?? showBookmarksBar;
    javascriptEnabled = _prefs!.getBool('javascriptEnabled') ?? javascriptEnabled;
    blockPopups = _prefs!.getBool('blockPopups') ?? blockPopups;
    doNotTrack = _prefs!.getBool('doNotTrack') ?? doNotTrack;
    blockTrackers = _prefs!.getBool('blockTrackers') ?? blockTrackers;
    blockThirdPartyCookies = _prefs!.getBool('blockThirdPartyCookies') ?? blockThirdPartyCookies;
    memorySaver = _prefs!.getBool('memorySaver') ?? memorySaver;
    preloadPages = _prefs!.getBool('preloadPages') ?? preloadPages;

    customThemes = _readThemes('custom_themes');
    if (_prefs!.containsKey('bookmarks')) {
      bookmarks = _readList('bookmarks');
    }
    history = _readList('history');
  }

  List<RazedPalette> _readThemes(String key) {
    final raw = _prefs?.getString(key);
    if (raw == null) return [];
    try {
      return (jsonDecode(raw) as List)
          .map((e) => RazedPalette.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  void _writeThemes() {
    _prefs?.setString('custom_themes', jsonEncode(customThemes.map((t) => t.toJson()).toList()));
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

  void _scheduleHistorySave() {
    _historySaveTimer?.cancel();
    _historySaveTimer = Timer(const Duration(milliseconds: 500), () {
      _writeList('history', history);
    });
  }

  @override
  void dispose() {
    _historySaveTimer?.cancel();
    addressFocus.dispose();
    super.dispose();
  }

  // ───────── Настройки и темы ─────────

  void setTheme(String id) {
    themeId = id;
    _prefs?.setString('theme', id);
    notifyListeners();
  }

  void saveCustomTheme(RazedPalette p) {
    final idx = customThemes.indexWhere((t) => t.id == p.id);
    if (idx >= 0) {
      customThemes[idx] = p;
    } else {
      customThemes.add(p);
    }
    _writeThemes();
    themeId = p.id;
    _prefs?.setString('theme', p.id);
    notifyListeners();
  }

  void deleteCustomTheme(String id) {
    customThemes.removeWhere((t) => t.id == id);
    _writeThemes();
    if (themeId == id) {
      themeId = 'graphite';
      _prefs?.setString('theme', themeId);
    }
    notifyListeners();
  }

  RazedPalette importChromeTheme(String rawJson) {
    final p = parseChromeThemeJson(rawJson);
    saveCustomTheme(p);
    return p;
  }

  void setEngine(String id) {
    engineId = id;
    _prefs?.setString('engine', id);
    notifyListeners();
  }

  void setCustomSearchUrl(String value) {
    customSearchUrl = value.trim();
    _prefs?.setString('customSearchUrl', customSearchUrl);
    notifyListeners();
  }

  void updateBool(String key, bool value) {
    switch (key) {
      case 'showBookmarksBar':
        showBookmarksBar = value;
      case 'javascriptEnabled':
        javascriptEnabled = value;
      case 'blockPopups':
        blockPopups = value;
      case 'doNotTrack':
        doNotTrack = value;
      case 'blockTrackers':
        blockTrackers = value;
      case 'blockThirdPartyCookies':
        blockThirdPartyCookies = value;
      case 'memorySaver':
        memorySaver = value;
      case 'preloadPages':
        preloadPages = value;
      default:
        return;
    }
    _prefs?.setBool(key, value);
    notifyListeners();
  }

  void resetSettings() {
    engineId = 'google';
    customSearchUrl = 'https://search.brave.com/search?q=%s';
    showBookmarksBar = true;
    javascriptEnabled = true;
    blockPopups = true;
    doNotTrack = true;
    blockTrackers = true;
    blockThirdPartyCookies = true;
    memorySaver = true;
    preloadPages = false;
    bookmarks = List<SiteEntry>.of(defaultBookmarks);
    _writeList('bookmarks', bookmarks);
    _prefs?.setString('engine', engineId);
    notifyListeners();
  }

  // ───────── Вкладки ─────────

  void newTab({String? url}) {
    tabs.add(BrowserTab(url: url == null ? null : resolveInput(url, engine)));
    current = tabs.length - 1;
    notifyListeners();
  }

  void selectTab(int index) {
    if (index < 0 || index >= tabs.length || index == current) return;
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

  /// Вызывается из WebView, с квантованием прогресса для снижения лишних перерисовок.
  void tabChanged({double? progress}) {
    if (progress != null && (progress - _lastReportedProgress).abs() < 0.03 && progress < 1) {
      return;
    }
    if (progress != null) _lastReportedProgress = progress;
    notifyListeners();
  }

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

  void addBookmark(String title, String rawUrl) {
    final url = resolveInput(rawUrl, engine);
    if (url.isEmpty) return;
    final label = title.trim().isEmpty ? displayHost(url) : title.trim();
    bookmarks.removeWhere((b) => b.url == url);
    bookmarks.insert(0, SiteEntry(title: label, url: url));
    _writeList('bookmarks', bookmarks);
    notifyListeners();
  }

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

  void resetBookmarks() {
    bookmarks = List<SiteEntry>.of(defaultBookmarks);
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
    _scheduleHistorySave();
  }

  void removeHistory(SiteEntry entry) {
    history.remove(entry);
    _scheduleHistorySave();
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
