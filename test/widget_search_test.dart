import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:algorithm_book_app/data/library_notifier.dart';
import 'package:algorithm_book_app/ui/reader/reader_page.dart';
import 'package:algorithm_book_app/ui/search/search_page.dart';
import 'widget_fake_store.dart';

void main() {
  const id1 = '第1章-核心套路篇/1.1-框架思维.md';
  const id2 = '第1章-核心套路篇/1.2-动态规划框架.md';
  final bundle = FakeIndexBundle({
    'assets/content/index.json': testIndexRaw,
    'assets/content/$id1': '动态规划的核心是状态转移方程。',
    'assets/content/$id2': '回溯算法就是穷举。',
  });

  testWidgets('搜索正文命中并打开阅读页高亮', (tester) async {
    final store = FakeLibraryStore();
    await tester.pumpWidget(MaterialApp(
        home: SearchPage(
            bundle: bundle, store: store, notifier: LibraryNotifier())));
    await tester.pumpAndSettle();
    expect(find.text('输入关键词搜索全书'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '状态转移');
    await tester.pumpAndSettle();
    expect(find.text('框架思维'), findsOneWidget);
    expect(find.textContaining('状态转移方程'), findsOneWidget);

    await tester.tap(find.text('框架思维'));
    await tester.pumpAndSettle();
    expect(find.byType(ReaderPage), findsOneWidget);
    expect(find.textContaining('状态转移方程'), findsOneWidget);
  });

  testWidgets('无命中提示', (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: SearchPage(
            bundle: bundle,
            store: FakeLibraryStore(),
            notifier: LibraryNotifier())));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '不存在的词');
    await tester.pumpAndSettle();
    expect(find.text('没有找到「不存在的词」'), findsOneWidget);
  });
}