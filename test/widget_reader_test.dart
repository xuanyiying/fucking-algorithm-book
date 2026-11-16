import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:algorithm_book_app/content/article_index.dart';
import 'package:algorithm_book_app/data/library_notifier.dart';
import 'package:algorithm_book_app/ui/reader/reader_page.dart';
import 'widget_fake_store.dart';

const articleId = '第1章-核心套路篇/1.1-框架思维.md';

final testBundle = FakeIndexBundle({
  'assets/content/index.json': testIndexRaw,
  'assets/content/$articleId': '''
## 一、存储方式

正文段落，包含**加粗**文字。

```java
public int fib(int n) { return n <= 1 ? n : fib(n-1) + fib(n-2); }
```

![图](assets/pictures/不存在/占位.png)

[外部链接](https://example.com)

${List.generate(60, (i) => '填充段落 $i，用于撑开滚动区域以触发自动已读。').join('\n\n')}
''',
});

ReaderPage makeReader(FakeLibraryStore store) => ReaderPage(
    article: const Article(1, '框架思维', articleId),
    bundle: testBundle,
    store: store,
    notifier: LibraryNotifier());

void main() {
  testWidgets('渲染标题/正文/代码/图片占位', (tester) async {
    final store = FakeLibraryStore();
    await tester.pumpWidget(MaterialApp(home: makeReader(store)));
    await tester.pumpAndSettle();
    expect(find.text('一、存储方式'), findsOneWidget);
    expect(find.textContaining('正文段落'), findsOneWidget);
    expect(find.textContaining('public int fib'), findsOneWidget);
    expect(find.byIcon(Icons.broken_image), findsOneWidget);
  });

  testWidgets('恢复上次滚动位置', (tester) async {
    final store = FakeLibraryStore();
    await store.saveProgress(articleId, 0.5, false);
    await tester.pumpWidget(MaterialApp(home: makeReader(store)));
    await tester.pumpAndSettle();
    final controller = tester
        .state<ReaderPageState>(find.byType(ReaderPage))
        .scrollControllerForTest;
    expect(controller.offset, greaterThan(0));
  });

  testWidgets('滚到底自动标记已读', (tester) async {
    final store = FakeLibraryStore();
    await tester.pumpWidget(MaterialApp(home: makeReader(store)));
    await tester.pumpAndSettle();
    final controller = tester
        .state<ReaderPageState>(find.byType(ReaderPage))
        .scrollControllerForTest;
    controller.jumpTo(controller.position.maxScrollExtent);
    await tester.pumpAndSettle();
    final p = await store.getProgress(articleId);
    expect(p!.isRead, isTrue);
  });

  testWidgets('书签切换', (tester) async {
    final store = FakeLibraryStore();
    await tester.pumpWidget(MaterialApp(home: makeReader(store)));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.bookmark_border));
    await tester.pumpAndSettle();
    expect(await store.isBookmarked(articleId), isTrue);
    expect(find.byIcon(Icons.bookmark), findsOneWidget);
  });

  testWidgets('添加笔记', (tester) async {
    final store = FakeLibraryStore();
    await tester.pumpWidget(MaterialApp(home: makeReader(store)));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.note_add));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '重点：遍历+访问');
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect((await store.notesFor(articleId)).first.content, '重点：遍历+访问');
  });
}
