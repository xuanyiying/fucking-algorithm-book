import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:algorithm_book_app/data/library_notifier.dart';
import 'package:algorithm_book_app/ui/bookmarks/bookmarks_page.dart';
import 'widget_fake_store.dart';

void main() {
  testWidgets('书签与笔记按文章分组展示，可删笔记', (tester) async {
    final store = FakeLibraryStore();
    final notifier = LibraryNotifier();
    final bundle = FakeIndexBundle({'assets/content/index.json': testIndexRaw});
    await store.toggleBookmark('第1章-核心套路篇/1.1-框架思维.md');
    await store.addNote('第1章-核心套路篇/1.1-框架思维.md', '重点笔记');
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: BookmarksPage(
                store: store, notifier: notifier, bundle: bundle))));
    await tester.pumpAndSettle();
    expect(find.text('框架思维'), findsOneWidget);
    expect(find.textContaining('重点笔记'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    expect(
        (await store.notesFor('第1章-核心套路篇/1.1-框架思维.md')), isEmpty);
  });
}
