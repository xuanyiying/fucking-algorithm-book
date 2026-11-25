import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:algorithm_book_app/data/settings_notifier.dart';
import 'package:algorithm_book_app/ui/settings/settings_sheet.dart';
import 'widget_fake_store.dart';

void main() {
  test('load 读取持久化值，非法值回落默认', () async {
    final store = FakeLibraryStore();
    final settings = SettingsNotifier(store);
    await settings.load();
    expect(settings.themeMode, ThemeMode.system);
    expect(settings.fontScale, 1.0);

    store.settings['themeMode'] = 'dark';
    store.settings['fontScale'] = '1.4';
    await settings.load();
    expect(settings.themeMode, ThemeMode.dark);
    expect(settings.fontScale, 1.4);

    store.settings['themeMode'] = 'bogus';
    store.settings['fontScale'] = 'abc';
    await settings.load();
    expect(settings.themeMode, ThemeMode.system);
    expect(settings.fontScale, 1.0);
  });

  test('set 写入 store 并通知', () async {
    final store = FakeLibraryStore();
    final settings = SettingsNotifier(store);
    var notified = 0;
    settings.addListener(() => notified++);
    await settings.setThemeMode(ThemeMode.light);
    await settings.setFontScale(1.2);
    expect(store.settings['themeMode'], 'light');
    expect(store.settings['fontScale'], '1.2');
    expect(notified, 2);
  });

  testWidgets('设置面板切换主题与字号', (tester) async {
    final store = FakeLibraryStore();
    final settings = SettingsNotifier(store);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Builder(
                builder: (context) => TextButton(
                    onPressed: () => showSettingsSheet(context, settings),
                    child: const Text('打开设置'))))));
    await tester.tap(find.text('打开设置'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('深色'));
    await tester.pumpAndSettle();
    expect(settings.themeMode, ThemeMode.dark);
    expect(store.settings['themeMode'], 'dark');

    tester.widget<Slider>(find.byType(Slider)).onChanged!(1.4);
    await tester.pumpAndSettle();
    expect(settings.fontScale, 1.4);
    expect(store.settings['fontScale'], '1.4');
    expect(find.text('字号 140%'), findsOneWidget);
  });
}