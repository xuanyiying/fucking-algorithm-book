import 'package:flutter_test/flutter_test.dart';
import 'package:algorithm_book_app/content/search_index.dart';
import 'widget_fake_store.dart';

void main() {
  const id1 = '第1章-核心套路篇/1.1-框架思维.md';
  const id2 = '第1章-核心套路篇/1.2-动态规划框架.md';
  final bundle = FakeIndexBundle({
    'assets/content/index.json': testIndexRaw,
    'assets/content/$id1':
        '# 框架思维\n\n动态规划的核心是**状态转移方程**。\n\nBFS 用队列逐层遍历。\n\n![图](assets/pictures/x.png)',
    'assets/content/$id2': '回溯算法就是穷举所有可能。',
  });

  test('正文命中返回摘要片段', () async {
    final index = await ArticleSearch.build(bundle: bundle);
    final hits = index.search('状态转移');
    expect(hits.length, 1);
    expect(hits.first.article.id, id1);
    expect(hits.first.titleMatch, isFalse);
    expect(hits.first.snippet, contains('状态转移方程'));
    expect(hits.first.snippet, isNot(contains('**')));
  });

  test('标题命中排在正文命中之前', () async {
    final index = await ArticleSearch.build(bundle: bundle);
    final hits = index.search('规划');
    expect(hits.length, 2);
    expect(hits.first.article.id, id2, reason: '标题命中优先');
    expect(hits.first.titleMatch, isTrue);
    expect(hits.last.article.id, id1);
    expect(hits.last.titleMatch, isFalse);
  });

  test('大小写不敏感', () async {
    final index = await ArticleSearch.build(bundle: bundle);
    expect(index.search('bfs').single.article.id, id1);
  });

  test('空查询与无命中', () async {
    final index = await ArticleSearch.build(bundle: bundle);
    expect(index.search('  '), isEmpty);
    expect(index.search('不存在的词'), isEmpty);
  });

  test('querySegments 切分命中片段', () {
    expect(querySegments('Hello World hello', 'hello'),
        [('Hello', true), (' World ', false), ('hello', true)]);
    expect(querySegments('abc', ''), [('abc', false)]);
    expect(querySegments('abc', 'x'), [('abc', false)]);
  });
}