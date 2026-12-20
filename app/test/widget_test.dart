import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:razed/app_state.dart';
import 'package:razed/main.dart';

void main() {
  testWidgets('стартовая страница, вкладки и смена темы', (tester) async {
    final state = AppState();
    await tester.pumpWidget(RazedApp(state: state));

    expect(find.text('Razed'), findsOneWidget);
    expect(find.text('Википедия'), findsOneWidget);

    state.newTab();
    await tester.pump();
    expect(state.tabs.length, 2);

    state.closeTab(1);
    await tester.pump();
    expect(state.tabs.length, 1);

    state.setTheme('paper');
    await tester.pumpAndSettle(); // тема меняется с плавной анимацией
    expect(Theme.of(tester.element(find.text('Razed'))).brightness, Brightness.light);
  });
}
