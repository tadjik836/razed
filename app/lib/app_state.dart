import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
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

/// Профиль пользователя. Пароль хранится только в виде SHA-256 хеша с солью.
class UserProfile {
  const UserProfile({
    required this.name,
    required this.email,
    required this.avatarIndex,
    required this.salt,
    required this.passwordHash,
    this.isVerified = false,
    this.authProvider = 'email',
    this.customAvatarBase64,
  });

  final String name;
  final String email;
  final int avatarIndex;
  final String salt;
  final String passwordHash;
  final bool isVerified;
  final String authProvider;
  final String? customAvatarBase64;

  UserProfile copyWith({
    String? name,
    int? avatarIndex,
    bool? isVerified,
    String? authProvider,
    String? customAvatarBase64,
    bool clearCustomAvatar = false,
  }) =>
      UserProfile(
        name: name ?? this.name,
        email: email,
        avatarIndex: avatarIndex ?? this.avatarIndex,
        salt: salt,
        passwordHash: passwordHash,
        isVerified: isVerified ?? this.isVerified,
        authProvider: authProvider ?? this.authProvider,
        customAvatarBase64: clearCustomAvatar ? null : (customAvatarBase64 ?? this.customAvatarBase64),
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'email': email,
        'avatarIndex': avatarIndex,
        'salt': salt,
        'passwordHash': passwordHash,
        'isVerified': isVerified,
        'authProvider': authProvider,
        'customAvatarBase64': customAvatarBase64,
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        name: (json['name'] as String?) ?? '',
        email: (json['email'] as String?) ?? '',
        avatarIndex: (json['avatarIndex'] as int?) ?? 0,
        salt: (json['salt'] as String?) ?? '',
        passwordHash: (json['passwordHash'] as String?) ?? '',
        isVerified: (json['isVerified'] as bool?) ?? false,
        authProvider: (json['authProvider'] as String?) ?? 'email',
        customAvatarBase64: json['customAvatarBase64'] as String?,
      );
}

enum DownloadStatus { downloading, completed, failed, canceled }

/// Запись менеджера загрузок.
class DownloadItem {
  DownloadItem({
    required this.id,
    required this.fileName,
    required this.url,
    required this.filePath,
    this.receivedBytes = 0,
    this.totalBytes = -1,
    this.status = DownloadStatus.downloading,
    this.error,
    DateTime? time,
  }) : time = time ?? DateTime.now();

  final String id;
  final String fileName;
  final String url;
  String filePath;
  int receivedBytes;
  int totalBytes;
  DownloadStatus status;
  String? error;
  final DateTime time;

  double? get progress =>
      totalBytes > 0 ? (receivedBytes / totalBytes).clamp(0.0, 1.0) : null;

  Map<String, dynamic> toJson() => {
        'id': id,
        'fileName': fileName,
        'url': url,
        'filePath': filePath,
        'receivedBytes': receivedBytes,
        'totalBytes': totalBytes,
        'status': status.name,
        'error': error,
        'time': time.millisecondsSinceEpoch,
      };

  factory DownloadItem.fromJson(Map<String, dynamic> json) {
    final rawStatus = json['status'] as String?;
    var status = DownloadStatus.values.firstWhere(
      (s) => s.name == rawStatus,
      orElse: () => DownloadStatus.failed,
    );
    if (status == DownloadStatus.downloading) {
      status = DownloadStatus.failed;
    }
    return DownloadItem(
      id: (json['id'] as String?) ?? '${DateTime.now().millisecondsSinceEpoch}',
      fileName: (json['fileName'] as String?) ?? 'file',
      url: (json['url'] as String?) ?? '',
      filePath: (json['filePath'] as String?) ?? '',
      receivedBytes: (json['receivedBytes'] as int?) ?? 0,
      totalBytes: (json['totalBytes'] as int?) ?? -1,
      status: status,
      error: json['error'] as String?,
      time: DateTime.fromMillisecondsSinceEpoch((json['time'] as int?) ?? 0),
    );
  }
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
/// история, профиль, загрузки и расширенные настройки в стиле Chrome.
class AppState extends ChangeNotifier {
  SharedPreferences? _prefs;
  Timer? _historySaveTimer;
  Timer? _downloadUiTimer;
  double _lastReportedProgress = 1;
  final Map<String, http.Client> _activeDownloadClients = {};

  String themeId = 'graphite';
  String engineId = 'razed';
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
  List<DownloadItem> downloads = [];

  final List<UserProfile> _accounts = [];
  String? _currentEmail;

  final List<BrowserTab> tabs = [BrowserTab()];
  int current = 0;

  /// Фокус адресной строки (Ctrl+L на Windows).
  final FocusNode addressFocus = FocusNode(debugLabel: 'address');

  List<RazedPalette> get allPalettes => [...razedPalettes, ...customThemes];
  RazedPalette get palette => paletteById(themeId, allPalettes);

  UserProfile? get profile {
    if (_currentEmail == null) return null;
    for (final acc in _accounts) {
      if (acc.email.toLowerCase() == _currentEmail!.toLowerCase()) return acc;
    }
    return null;
  }

  int get activeDownloadsCount =>
      downloads.where((d) => d.status == DownloadStatus.downloading).length;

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
    downloads = _readDownloads();
    _readAccounts();
    _currentEmail = _prefs!.getString('current_profile_email');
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

  void _readAccounts() {
    _accounts.clear();
    final raw = _prefs?.getString('accounts');
    if (raw == null) return;
    try {
      for (final item in jsonDecode(raw) as List) {
        _accounts.add(UserProfile.fromJson(Map<String, dynamic>.from(item as Map)));
      }
    } catch (_) {}
  }

  void _writeAccounts() {
    _prefs?.setString('accounts', jsonEncode(_accounts.map((a) => a.toJson()).toList()));
  }

  List<DownloadItem> _readDownloads() {
    final raw = _prefs?.getString('downloads');
    if (raw == null) return [];
    try {
      return (jsonDecode(raw) as List)
          .map((e) => DownloadItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  void _writeDownloads() {
    _prefs?.setString('downloads', jsonEncode(downloads.map((d) => d.toJson()).toList()));
  }

  void _scheduleHistorySave() {
    _historySaveTimer?.cancel();
    _historySaveTimer = Timer(const Duration(milliseconds: 500), () {
      _writeList('history', history);
    });
  }

  void _scheduleDownloadNotify() {
    if (_downloadUiTimer?.isActive ?? false) return;
    _downloadUiTimer = Timer(const Duration(milliseconds: 120), () {
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _historySaveTimer?.cancel();
    _downloadUiTimer?.cancel();
    for (final c in _activeDownloadClients.values) {
      c.close();
    }
    _activeDownloadClients.clear();
    addressFocus.dispose();
    super.dispose();
  }

  // ───────── Профиль, OAuth и проверка почты ─────────

  /// Адрес backend-сервера для OAuth и SMTP-кодов задаётся через:
  /// --dart-define=AUTH_API_URL=https://...
  static const String authApiUrl = String.fromEnvironment('AUTH_API_URL');

  static final RegExp _strictEmailRegex = RegExp(
    r"^[a-zA-Z0-9.!#$%&'*+/=?^_`{|}~-]{1,64}@(?:[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?\.)+[a-zA-Z]{2,24}$",
  );

  static bool isValidEmail(String email) {
    final clean = email.trim().toLowerCase();
    return clean.length <= 254 && _strictEmailRegex.hasMatch(clean);
  }

  static String _generateSalt() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    return base64UrlEncode(bytes);
  }

  static String _hashPassword(String password, String salt) {
    final bytes = utf8.encode('$salt::$password');
    return sha256.convert(bytes).toString();
  }

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }

  Future<String?> registerProfile({
    required String name,
    required String email,
    required String password,
    required int avatarIndex,
    String? customAvatarBase64,
  }) async {
    final cleanName = name.trim();
    final cleanEmail = email.trim().toLowerCase();
    if (cleanName.isEmpty) return 'Введите имя.';
    if (!isValidEmail(cleanEmail)) {
      return 'Введите корректный email (например, name@mail.ru).';
    }
    if (password.length < 6) {
      return 'Пароль должен быть не короче 6 символов.';
    }
    if (_accounts.any((a) => a.email.toLowerCase() == cleanEmail && a.isVerified)) {
      return 'Аккаунт с таким email уже существует.';
    }

    if (authApiUrl.isEmpty) {
      return 'Для отправки 6-значного кода подтверждения задайте --dart-define=AUTH_API_URL=https://... с настроенным SMTP. Вход без подтверждения почты заблокирован.';
    }

    try {
      final resp = await http.post(
        Uri.parse('$authApiUrl/api/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'name': cleanName,
          'email': cleanEmail,
          'password': password,
          'avatarIndex': avatarIndex,
          'customAvatar': customAvatarBase64 == null ? null : 'data:image/jpeg;base64,$customAvatarBase64',
        }),
      );
      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        final salt = _generateSalt();
        final hash = _hashPassword(password, salt);
        _accounts.removeWhere((a) => a.email.toLowerCase() == cleanEmail);
        _accounts.add(UserProfile(
          name: cleanName,
          email: cleanEmail,
          avatarIndex: avatarIndex,
          salt: salt,
          passwordHash: hash,
          isVerified: false,
          authProvider: 'email',
          customAvatarBase64: customAvatarBase64,
        ));
        _writeAccounts();
        notifyListeners();
        return null;
      }
      return (data['error'] as String?) ?? 'Не удалось отправить код подтверждения.';
    } catch (_) {
      return 'Не удалось связаться с сервером подтверждения почты.';
    }
  }

  Future<String?> verifyEmailCode({
    required String email,
    required String code,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final cleanCode = code.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(cleanCode)) {
      return 'Код подтверждения должен состоять из 6 цифр.';
    }
    if (authApiUrl.isEmpty) {
      return 'Сервер проверки почты (AUTH_API_URL) не настроен.';
    }
    try {
      final resp = await http.post(
        Uri.parse('$authApiUrl/api/auth/verify-email'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': cleanEmail, 'code': cleanCode}),
      );
      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        final idx = _accounts.indexWhere((a) => a.email.toLowerCase() == cleanEmail);
        if (idx >= 0) {
          _accounts[idx] = _accounts[idx].copyWith(isVerified: true);
        } else {
          final user = Map<String, dynamic>.from((data['user'] as Map?) ?? {});
          _accounts.add(UserProfile(
            name: (user['name'] as String?) ?? cleanEmail.split('@').first,
            email: cleanEmail,
            avatarIndex: (user['avatarIndex'] as int?) ?? 0,
            salt: '',
            passwordHash: '',
            isVerified: true,
            authProvider: 'email',
          ));
        }
        _currentEmail = cleanEmail;
        _writeAccounts();
        _prefs?.setString('current_profile_email', cleanEmail);
        notifyListeners();
        return null;
      }
      return (data['error'] as String?) ?? 'Неверный код подтверждения.';
    } catch (_) {
      return 'Ошибка связи с сервером проверки.';
    }
  }

  Future<String?> resendVerificationCode(String email) async {
    final cleanEmail = email.trim().toLowerCase();
    if (!isValidEmail(cleanEmail)) return 'Введите корректный email.';
    if (authApiUrl.isEmpty) {
      return 'Сервер отправки кода (AUTH_API_URL) не настроен.';
    }
    try {
      final resp = await http.post(
        Uri.parse('$authApiUrl/api/auth/resend-code'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': cleanEmail}),
      );
      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      if (resp.statusCode >= 200 && resp.statusCode < 300) return null;
      return (data['error'] as String?) ?? 'Не удалось отправить код повторно.';
    } catch (_) {
      return 'Ошибка связи с сервером.';
    }
  }

  Future<Uri?> fetchOAuthUrl(String provider) async {
    if (authApiUrl.isEmpty) return null;
    try {
      final resp = await http.get(
        Uri.parse('$authApiUrl/api/auth/url?provider=${Uri.encodeQueryComponent(provider)}'),
      );
      if (resp.statusCode < 200 || resp.statusCode >= 300) return null;
      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      final url = data['url'] as String?;
      return url == null ? null : Uri.tryParse(url);
    } catch (_) {
      return null;
    }
  }

  String? loginProfile({
    required String email,
    required String password,
  }) {
    final cleanEmail = email.trim().toLowerCase();
    if (!isValidEmail(cleanEmail)) {
      return 'Введите корректный email.';
    }
    final idx = _accounts.indexWhere((a) => a.email.toLowerCase() == cleanEmail);
    if (idx < 0) return 'Аккаунт с таким email не найден.';
    final acc = _accounts[idx];
    if (!_constantTimeEquals(_hashPassword(password, acc.salt), acc.passwordHash)) {
      return 'Неверный пароль.';
    }
    if (!acc.isVerified) {
      return 'Email не подтверждён. Введите 6-значный код подтверждения.';
    }
    _currentEmail = acc.email;
    _prefs?.setString('current_profile_email', acc.email);
    notifyListeners();
    return null;
  }

  void updateProfile({
    String? name,
    int? avatarIndex,
    String? customAvatarBase64,
    bool clearCustomAvatar = false,
  }) {
    final currentProfile = profile;
    if (currentProfile == null) return;
    final idx = _accounts.indexWhere((a) => a.email == currentProfile.email);
    if (idx < 0) return;
    final updatedName = name?.trim();
    _accounts[idx] = currentProfile.copyWith(
      name: (updatedName != null && updatedName.isNotEmpty) ? updatedName : null,
      avatarIndex: avatarIndex,
      customAvatarBase64: customAvatarBase64,
      clearCustomAvatar: clearCustomAvatar,
    );
    _writeAccounts();
    notifyListeners();
  }

  void signOut() {
    _currentEmail = null;
    _prefs?.remove('current_profile_email');
    notifyListeners();
  }

  // ───────── Менеджер загрузок ─────────

  static String _sanitizeFileName(String raw) {
    var name = raw.replaceAll('\\', '/').split('/').last.trim();
    name = name.replaceAll(RegExp(r'[\x00-\x1F<>:"/\\|?*]'), '_');
    name = name.replaceAll('..', '_');
    if (name.isEmpty || name == '.' || name == '_') {
      name = 'download_${DateTime.now().millisecondsSinceEpoch}';
    }
    if (name.length > 120) {
      final dot = name.lastIndexOf('.');
      if (dot > 0 && name.length - dot <= 16) {
        final ext = name.substring(dot);
        name = name.substring(0, 120 - ext.length) + ext;
      } else {
        name = name.substring(0, 120);
      }
    }
    return name;
  }

  Future<Directory> _resolveDownloadsDir() async {
    if (Platform.isAndroid) {
      final publicDownloads = Directory('/storage/emulated/0/Download');
      try {
        if (await publicDownloads.exists()) {
          final testFile = File('${publicDownloads.path}/.raze_write_test');
          await testFile.writeAsString('');
          await testFile.delete();
          return publicDownloads;
        }
      } catch (_) {}
      final ext = await getExternalStorageDirectory();
      if (ext != null) {
        final sub = Directory('${ext.path}/Downloads');
        await sub.create(recursive: true);
        return sub;
      }
    }
    final dir = await getDownloadsDirectory();
    if (dir != null) {
      await dir.create(recursive: true);
      return dir;
    }
    final fallback = await getApplicationDocumentsDirectory();
    final sub = Directory('${fallback.path}/Downloads');
    await sub.create(recursive: true);
    return sub;
  }

  Future<String> _uniqueFilePath(Directory dir, String fileName) async {
    final baseDir = dir.absolute.path;
    final sep = Platform.pathSeparator;
    final safeName = _sanitizeFileName(fileName);
    var candidate = '$baseDir$sep$safeName';
    if (!await File(candidate).exists()) return candidate;

    final dot = safeName.lastIndexOf('.');
    final stem = dot > 0 ? safeName.substring(0, dot) : safeName;
    final ext = dot > 0 ? safeName.substring(dot) : '';
    var counter = 1;
    while (counter < 1000) {
      candidate = '$baseDir$sep$stem ($counter)$ext';
      if (!await File(candidate).exists()) return candidate;
      counter++;
    }
    return '$baseDir$sep${DateTime.now().millisecondsSinceEpoch}_$safeName';
  }

  Future<DownloadItem?> startDownload({
    required String url,
    String? suggestedFilename,
    String? userAgent,
  }) async {
    final uri = Uri.tryParse(url);
    if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
      return null;
    }

    final rawName = (suggestedFilename != null && suggestedFilename.trim().isNotEmpty)
        ? suggestedFilename.trim()
        : (uri.pathSegments.isNotEmpty ? uri.pathSegments.last : 'download');
    final cleanName = _sanitizeFileName(rawName);

    final id = 'dl-${DateTime.now().microsecondsSinceEpoch}';
    final dir = await _resolveDownloadsDir();
    final filePath = await _uniqueFilePath(dir, cleanName);
    final finalName = filePath.replaceAll('\\', '/').split('/').last;

    // Дополнительная проверка, что путь строго внутри папки загрузок
    final dirPrefix = dir.absolute.path.endsWith(Platform.pathSeparator)
        ? dir.absolute.path
        : '${dir.absolute.path}${Platform.pathSeparator}';
    if (!File(filePath).absolute.path.startsWith(dirPrefix)) {
      return null;
    }

    final item = DownloadItem(
      id: id,
      fileName: finalName,
      url: url,
      filePath: filePath,
      status: DownloadStatus.downloading,
    );
    downloads.insert(0, item);
    _writeDownloads();
    notifyListeners();

    final client = http.Client();
    _activeDownloadClients[id] = client;

    unawaited(_performDownload(client, uri, item, userAgent));
    return item;
  }

  Future<void> _performDownload(
    http.Client client,
    Uri uri,
    DownloadItem item,
    String? userAgent,
  ) async {
    IOSink? sink;
    try {
      final request = http.Request('GET', uri);
      if (userAgent != null && userAgent.isNotEmpty) {
        request.headers['User-Agent'] = userAgent;
      }
      final response = await client.send(request);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException('HTTP ${response.statusCode}');
      }
      item.totalBytes = response.contentLength ?? -1;
      final file = File(item.filePath);
      sink = file.openWrite();

      await for (final chunk in response.stream) {
        if (item.status == DownloadStatus.canceled) break;
        sink.add(chunk);
        item.receivedBytes += chunk.length;
        _scheduleDownloadNotify();
      }
      await sink.flush();
      await sink.close();
      sink = null;

      if (item.status == DownloadStatus.canceled) {
        if (await file.exists()) await file.delete();
      } else {
        item.status = DownloadStatus.completed;
        if (item.totalBytes <= 0) item.totalBytes = item.receivedBytes;
      }
    } catch (e) {
      await sink?.close();
      if (item.status != DownloadStatus.canceled) {
        item.status = DownloadStatus.failed;
        item.error = e.toString();
      }
    } finally {
      _activeDownloadClients.remove(item.id)?.close();
      _writeDownloads();
      notifyListeners();
    }
  }

  void cancelDownload(DownloadItem item) {
    if (item.status != DownloadStatus.downloading) return;
    item.status = DownloadStatus.canceled;
    _activeDownloadClients.remove(item.id)?.close();
    _writeDownloads();
    notifyListeners();
  }

  void removeDownload(DownloadItem item) {
    if (item.status == DownloadStatus.downloading) {
      cancelDownload(item);
    }
    downloads.remove(item);
    _writeDownloads();
    notifyListeners();
  }

  void clearDownloads() {
    for (final d in downloads.where((x) => x.status == DownloadStatus.downloading).toList()) {
      cancelDownload(d);
    }
    downloads.clear();
    _writeDownloads();
    notifyListeners();
  }

  Future<void> openDownload(DownloadItem item) async {
    if (item.filePath.isEmpty) return;
    final file = File(item.filePath);
    if (!await file.exists()) return;
    await OpenFilex.open(item.filePath);
  }

  Future<void> showDownloadInFolder(DownloadItem item) async {
    if (item.filePath.isEmpty) return;
    final file = File(item.filePath);
    if (Platform.isWindows) {
      if (await file.exists()) {
        await Process.run('explorer.exe', ['/select,', file.absolute.path], runInShell: false);
      } else {
        await Process.run('explorer.exe', [file.parent.absolute.path], runInShell: false);
      }
    } else {
      final parentDir = file.parent;
      if (await parentDir.exists()) {
        await OpenFilex.open(parentDir.path);
      }
    }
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
    engineId = 'razed';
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
