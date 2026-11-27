import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:algorithm_book_app/content/article_index.dart';
import 'package:algorithm_book_app/data/library_notifier.dart';
import 'package:algorithm_book_app/data/settings_notifier.dart';
import 'package:algorithm_book_app/ui/reader/reader_page.dart';
import 'widget_fake_store.dart';

const articleId = '第1章-核心套路篇/1.1-框架思维.md';
const article2Id = '第1章-核心套路篇/1.2-动态规划框架.md';

final testBundle = FakeIndexBundle({
  'assets/content/index.json': testIndexRaw,
  'assets/content/$article2Id': '## 第二篇\n\n第二篇正文内容。',
  'assets/content/$articleId':
      '''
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

const multiLanguageMarkdown = '''
## 多语言实现

```java
int javaVersion = 1;
```

```python
python_version = 2
```

```go
var goVersion = 3
```
''';

ReaderPage makeReader(FakeLibraryStore store) => ReaderPage(
  article: const Article(1, '框架思维', articleId),
  bundle: testBundle,
  store: store,
  notifier: LibraryNotifier(),
);

ReaderPage makeMultiLanguageReader(FakeLibraryStore store) => ReaderPage(
  article: const Article(1, '多语言实现', articleId),
  bundle: FakeIndexBundle({
    'assets/content/index.json': testIndexRaw,
    'assets/content/$articleId': multiLanguageMarkdown,
  }),
  store: store,
  notifier: LibraryNotifier(),
);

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

  testWidgets('首篇上一篇禁用，下一篇切换到第二篇', (tester) async {
    final store = FakeLibraryStore();
    await tester.pumpWidget(MaterialApp(home: makeReader(store)));
    await tester.pumpAndSettle();
    final prev = tester.widget<TextButton>(
      find.widgetWithText(TextButton, '上一篇'),
    );
    expect(prev.onPressed, isNull);
    await tester.tap(find.widgetWithText(TextButton, '下一篇'));
    await tester.pumpAndSettle();
    expect(find.text('第二篇正文内容。'), findsOneWidget);
    expect(find.text('动态规划框架'), findsOneWidget);
    final next = tester.widget<TextButton>(
      find.widgetWithText(TextButton, '下一篇'),
    );
    expect(next.onPressed, isNull, reason: '末篇没有下一篇');
    final prev2 = tester.widget<TextButton>(
      find.widgetWithText(TextButton, '上一篇'),
    );
    expect(prev2.onPressed, isNotNull);
  });

  testWidgets('代码块一键复制', (tester) async {
    final calls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        calls.add(call);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await tester.pumpWidget(MaterialApp(home: makeReader(FakeLibraryStore())));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.copy));
    await tester.pump();
    final clip = calls.where((c) => c.method == 'Clipboard.setData').single;
    expect((clip.arguments as Map)['text'], contains('public int fib'));
    expect(find.text('已复制'), findsOneWidget);
  });

  testWidgets('相邻不同语言代码块通过 Tab 切换', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: makeMultiLanguageReader(FakeLibraryStore())),
    );
    await tester.pumpAndSettle();

    expect(find.text('Java'), findsOneWidget);
    expect(find.text('Python'), findsOneWidget);
    expect(find.text('Go'), findsOneWidget);
    expect(find.textContaining('javaVersion'), findsOneWidget);
    expect(find.textContaining('python_version'), findsNothing);
    expect(find.textContaining('goVersion'), findsNothing);

    await tester.tap(find.text('Python'));
    await tester.pumpAndSettle();

    expect(find.textContaining('javaVersion'), findsNothing);
    expect(find.textContaining('python_version'), findsOneWidget);
    expect(find.textContaining('goVersion'), findsNothing);

    await tester.tap(find.text('Go'));
    await tester.pumpAndSettle();

    expect(find.textContaining('javaVersion'), findsNothing);
    expect(find.textContaining('python_version'), findsNothing);
    expect(find.textContaining('goVersion'), findsOneWidget);
  });

  testWidgets('真实文章的不同语言实现通过 Tab 切换', (tester) async {
    const primeArticleId = '第5章-高频面试系列/5.1-如何高效寻找素数.md';
    final bundle = FakeIndexBundle({
      'assets/content/index.json': testIndexRaw,
      'assets/content/$articleId':
          File('assets/content/$primeArticleId').readAsStringSync(),
    });
    await tester.pumpWidget(
      MaterialApp(
        home: ReaderPage(
          article: const Article(1, '如何高效寻找素数', articleId),
          bundle: bundle,
          store: FakeLibraryStore(),
          notifier: LibraryNotifier(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(TabBar), findsOneWidget);
    expect(find.text('Java'), findsOneWidget);
    expect(find.text('C++'), findsOneWidget);
    expect(find.textContaining('class Solution'), findsNothing);

    await tester.ensureVisible(find.text('C++'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('C++'));
    await tester.pumpAndSettle();

    expect(find.textContaining('class Solution'), findsOneWidget);
    expect(tester.widget<TabBar>(find.byType(TabBar)).controller!.index, 1);
  });

  testWidgets('动态规划文章保留多语言实现 Tab', (tester) async {
    const dpArticleId = '第1章-核心套路篇/1.2-动态规划解题套路框架.md';
    final bundle = FakeIndexBundle({
      'assets/content/index.json': testIndexRaw,
      'assets/content/$articleId': File('assets/content/$dpArticleId').readAsStringSync(),
    });
    await tester.pumpWidget(
      MaterialApp(
        home: ReaderPage(
          article: const Article(1, '动态规划解题套路框架', articleId),
          bundle: bundle,
          store: FakeLibraryStore(),
          notifier: LibraryNotifier(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(TabBar), findsWidgets);
    expect(find.text('Java'), findsWidgets);
    expect(find.text('Python'), findsWidgets);
    expect(find.text('C++'), findsWidgets);
  });

  testWidgets('相邻同语言代码块保持独立展示', (tester) async {
    const markdown = '''
```java
int first = 1;
```

```java
int second = 2;
```
''';
    final bundle = FakeIndexBundle({
      'assets/content/index.json': testIndexRaw,
      'assets/content/$articleId': markdown,
    });
    await tester.pumpWidget(
      MaterialApp(
        home: ReaderPage(
          article: const Article(1, '同语言实现', articleId),
          bundle: bundle,
          store: FakeLibraryStore(),
          notifier: LibraryNotifier(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(TabBar), findsNothing);
    expect(find.textContaining('int first'), findsOneWidget);
    expect(find.textContaining('int second'), findsOneWidget);
    expect(find.byIcon(Icons.copy), findsNWidgets(2));
  });

  testWidgets('语言别名相同的代码块保持独立展示', (tester) async {
    const markdown = '''
```bash
echo first
```

```sh
echo second
```
''';
    final bundle = FakeIndexBundle({
      'assets/content/index.json': testIndexRaw,
      'assets/content/$articleId': markdown,
    });
    await tester.pumpWidget(
      MaterialApp(
        home: ReaderPage(
          article: const Article(1, '语言别名', articleId),
          bundle: bundle,
          store: FakeLibraryStore(),
          notifier: LibraryNotifier(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(TabBar), findsNothing);
    expect(find.textContaining('echo first'), findsOneWidget);
    expect(find.textContaining('echo second'), findsOneWidget);
  });

  testWidgets('容器内代码块不参与顶层分组', (tester) async {
    const markdown = '''
```java
int javaVersion = 1;
```

> ```python
> python_version = 2
> ```

```go
var goVersion = 3;
```
''';
    final bundle = FakeIndexBundle({
      'assets/content/index.json': testIndexRaw,
      'assets/content/$articleId': markdown,
    });
    await tester.pumpWidget(
      MaterialApp(
        home: ReaderPage(
          article: const Article(1, '容器内代码', articleId),
          bundle: bundle,
          store: FakeLibraryStore(),
          notifier: LibraryNotifier(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(TabBar), findsNothing);
    expect(find.textContaining('javaVersion'), findsOneWidget);
    expect(find.textContaining('python_version'), findsOneWidget);
    expect(find.textContaining('goVersion'), findsOneWidget);
  });

  testWidgets('不相邻代码块保持独立展示', (tester) async {
    const markdown = '''
```java
int javaVersion = 1;
```

中间说明文字。

```python
python_version = 2
```
''';
    final bundle = FakeIndexBundle({
      'assets/content/index.json': testIndexRaw,
      'assets/content/$articleId': markdown,
    });
    await tester.pumpWidget(
      MaterialApp(
        home: ReaderPage(
          article: const Article(1, '不相邻实现', articleId),
          bundle: bundle,
          store: FakeLibraryStore(),
          notifier: LibraryNotifier(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(TabBar), findsNothing);
    expect(find.textContaining('javaVersion'), findsOneWidget);
    expect(find.textContaining('python_version'), findsOneWidget);
    expect(find.text('中间说明文字。'), findsOneWidget);
  });

  testWidgets('代码 Tab 复制当前语言代码', (tester) async {
    final calls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        calls.add(call);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await tester.pumpWidget(
      MaterialApp(home: makeMultiLanguageReader(FakeLibraryStore())),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Python'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.copy));
    await tester.pump();

    final clip = calls.where((c) => c.method == 'Clipboard.setData').single;
    expect((clip.arguments as Map)['text'], contains('python_version'));
    expect((clip.arguments as Map)['text'], isNot(contains('javaVersion')));
    expect(find.text('已复制'), findsOneWidget);
  });

  testWidgets('搜索词在正文中高亮', (tester) async {
    final store = FakeLibraryStore();
    await tester.pumpWidget(
      MaterialApp(
        home: ReaderPage(
          article: const Article(1, '框架思维', articleId),
          bundle: testBundle,
          store: store,
          notifier: LibraryNotifier(),
          highlightQuery: '加粗',
        ),
      ),
    );
    await tester.pumpAndSettle();
    bool hasHighlight(InlineSpan span) {
      var found = false;
      span.visitChildren((s) {
        if (s.style?.backgroundColor != null) found = true;
        return true;
      });
      return found;
    }

    final highlighted = tester
        .widgetList<RichText>(find.byType(RichText))
        .where((r) => hasHighlight(r.text));
    expect(highlighted, isNotEmpty);
  });

  testWidgets('字号设置应用到正文 textScaler', (tester) async {
    final store = FakeLibraryStore();
    final settings = SettingsNotifier(store);
    await settings.setFontScale(1.4);
    await tester.pumpWidget(
      MaterialApp(
        home: ReaderPage(
          article: const Article(1, '框架思维', articleId),
          bundle: testBundle,
          store: store,
          notifier: LibraryNotifier(),
          settings: settings,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(SelectionArea));
    expect(MediaQuery.textScalerOf(context).scale(10), 14);
    await settings.setFontScale(1.0);
    await tester.pumpAndSettle();
    expect(MediaQuery.textScalerOf(context).scale(10), 10);
  });

  testWidgets('深色模式下正常渲染', (tester) async {
    final store = FakeLibraryStore();
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(brightness: Brightness.light),
        darkTheme: ThemeData(brightness: Brightness.dark),
        themeMode: ThemeMode.dark,
        home: makeReader(store),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('正文段落'), findsOneWidget);
    expect(find.textContaining('public int fib'), findsOneWidget);
  });
}
