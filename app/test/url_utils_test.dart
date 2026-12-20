import 'package:flutter_test/flutter_test.dart';
import 'package:razed/url_utils.dart';

void main() {
  final google = engineById('google');

  test('адрес сайта получает https://', () {
    expect(resolveInput('github.com', google), 'https://github.com');
    expect(resolveInput('ru.wikipedia.org/wiki/Браузер', google),
        'https://ru.wikipedia.org/wiki/Браузер');
    expect(resolveInput('президент.рф', google), 'https://президент.рф');
  });

  test('полный адрес не меняется', () {
    expect(resolveInput('http://example.com', google), 'http://example.com');
  });

  test('локальные адреса открываются по http', () {
    expect(resolveInput('localhost:8080', google), 'http://localhost:8080');
    expect(resolveInput('192.168.0.1', google), 'http://192.168.0.1');
  });

  test('обычный текст уходит в поиск', () {
    expect(resolveInput('как сделать браузер', google),
        'https://www.google.com/search?q=%D0%BA%D0%B0%D0%BA+%D1%81%D0%B4%D0%B5%D0%BB%D0%B0%D1%82%D1%8C+%D0%B1%D1%80%D0%B0%D1%83%D0%B7%D0%B5%D1%80');
    expect(resolveInput('flutter', google), 'https://www.google.com/search?q=flutter');
  });

  test('короткие адреса для интерфейса', () {
    expect(displayHost('https://www.github.com/x'), 'github.com');
    expect(prettyUrl('https://www.github.com/'), 'github.com');
  });
}
