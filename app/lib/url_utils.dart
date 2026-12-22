/// Поисковая система, которая используется, если в адресную строку
/// ввели не адрес сайта, а обычный запрос.
class SearchEngine {
  const SearchEngine(this.id, this.name, this.template);

  final String id;
  final String name;
  final String template;

  String searchUrl(String query) =>
      template.replaceFirst('%s', Uri.encodeQueryComponent(query));
}

const searchEngines = <SearchEngine>[
  SearchEngine('razed', 'Razed Search', 'https://razed-search.' + 'netlify.app/?q=%s'),
  SearchEngine('google', 'Google', 'https://www.google.' + 'com/search?q=%s'),
  SearchEngine('yandex', 'Яндекс', 'https://yandex.' + 'ru/search/?text=%s'),
  SearchEngine('duckduckgo', 'DuckDuckGo', 'https://duckduckgo.' + 'com/?q=%s'),
  SearchEngine('bing', 'Bing', 'https://www.bing.' + 'com/search?q=%s'),
];

SearchEngine engineById(String id) => searchEngines.firstWhere(
      (e) => e.id == id,
      orElse: () => searchEngines.first,
    );

final _scheme = RegExp(r'^[a-zA-Z][a-zA-Z0-9+.\-]*://');
final _host = RegExp(r'^[^\s/]+\.[\p{L}]{2,}(:\d+)?([/?#].*)?$', unicode: true);
final _ip = RegExp(r'^\d{1,3}(\.\d{1,3}){3}(:\d+)?([/?#].*)?$');
final _localhost = RegExp(r'^localhost(:\d+)?([/?#].*)?$');

/// Превращает ввод пользователя в адрес: «github.com» → https://github.com,
/// «как испечь хлеб» → ссылка на поиск.
String resolveInput(String input, SearchEngine engine) {
  final text = input.trim();
  if (text.isEmpty) return '';
  if (_scheme.hasMatch(text) || text.startsWith('about:')) return text;
  if (!text.contains(' ')) {
    if (_localhost.hasMatch(text) || _ip.hasMatch(text)) return 'http://$text';
    if (_host.hasMatch(text)) return 'https://$text';
  }
  return engine.searchUrl(text);
}

/// Короткое имя сайта для вкладок и плиток: https://www.github.com/x → github.com
String displayHost(String url) {
  final uri = Uri.tryParse(url);
  if (uri == null || uri.host.isEmpty) return url;
  return uri.host.startsWith('www.') ? uri.host.substring(4) : uri.host;
}

/// Адрес без «https://» и завершающего слеша — для спокойной адресной строки.
String prettyUrl(String url) {
  var s = url.replaceFirst(RegExp(r'^https?://(www\.)?'), '');
  if (s.endsWith('/')) s = s.substring(0, s.length - 1);
  return s;
}

bool isSecure(String? url) => url != null && url.startsWith('https://');
