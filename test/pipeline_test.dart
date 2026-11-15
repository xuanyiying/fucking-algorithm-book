import 'package:flutter_test/flutter_test.dart';
import 'package:algorithm_book_app/src/content/pipeline.dart';

void main() {
  group('parseChapterDir', () {
    test('解析章节号与名称', () {
      final c = parseChapterDir('第1章-核心套路篇');
      expect(c, isNotNull);
      expect(c!.number, 1);
      expect(c.name, '核心套路篇');
    });
    test('不匹配返回 null', () => expect(parseChapterDir('pictures'), isNull));
  });

  group('parseArticleFile', () {
    test('解析序号与标题', () {
      final a = parseArticleFile('1.1-学习算法和刷题的框架思维.md');
      expect(a!.order, 1);
      expect(a.title, '学习算法和刷题的框架思维');
    });
    test('文件名尾空格容错', () {
      final a = parseArticleFile('2.12-经典动态规划：高楼扔鸡蛋 .md');
      expect(a!.order, 12);
      expect(a.title, '经典动态规划：高楼扔鸡蛋');
    });
    test('非文章文件返回 null', () => expect(parseArticleFile('README.md'), isNull));
  });

  group('文章排序', () {
    test('2.10 排在 2.2 之后（数字序）', () {
      final names = ['2.10-a.md', '2.2-b.md', '2.1-c.md', '2.13-d.md'];
      final sorted = sortArticleNames(names);
      expect(sorted, ['2.1-c.md', '2.2-b.md', '2.10-a.md', '2.13-d.md']);
    });
  });
}
