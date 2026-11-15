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

  group('cleanArticle', () {
    const fixture = '''
# 学习算法和刷题的框架思维


<p align='center'>
<a href="https://github.com/labuladong/fucking-algorithm"><img alt="GitHub" src="badge.png"></a>
</p>
相关推荐：
  * [twoSum问题的核心思想](https://labuladong.gitbook.io/algo)
  * [经典动态规划：高楼扔鸡蛋（进阶）](https://labuladong.gitbook.io/algo)

---

通知：如果本站对你学习算法有帮助，**请收藏网址**。
多宣传原创作者是你唯一能做的。

这是好久之前的一篇文章的修订版。

## 一、数据结构的存储方式

正文内容。''';

    test('移除徽章/相关推荐/通知/标题，保留正文', () {
      final cleaned = cleanArticle(fixture);
      expect(cleaned, isNot(contains('<p align')));
      expect(cleaned, isNot(contains('相关推荐')));
      expect(cleaned, isNot(contains('通知：')));
      expect(cleaned, isNot(contains('# 学习算法')));
      expect(cleaned, isNot(contains('badge.png')));
      expect(cleaned.startsWith('这是好久之前'), isTrue,
          reason: '开头推广块与孤儿 --- 应被移除，正文直接开始');
      expect(cleaned, contains('## 一、数据结构的存储方式'));
      expect(cleaned, contains('正文内容。'));
    });

    test('无推广块的普通 markdown 原样保留', () {
      const plain = '# 标题\n\n正文。\n\n## 小节\n内容\n';
      final cleaned = cleanArticle(plain);
      expect(cleaned, contains('正文。'));
      expect(cleaned, isNot(contains('# 标题')));
      expect(cleaned, contains('## 小节'));
    });
  });

  group('rewriteImages', () {
    test('URL 编码路径解码并改写为 asset 路径', () {
      final r = rewriteImages(
          '![title](../pictures/%E6%9C%80%E9%95%BF%E9%80%92%E5%A2%9E%E5%AD%90%E5%BA%8F%E5%88%97/title.png)');
      expect(r.markdown,
          '![title](assets/pictures/最长递增子序列/title.png)');
      expect(r.images, {'pictures/最长递增子序列/title.png'});
    });
    test('未编码中文路径', () {
      final r = rewriteImages('![](../pictures/正则/1.jpeg)');
      expect(r.markdown, '![](assets/pictures/正则/1.jpeg)');
      expect(r.images, {'pictures/正则/1.jpeg'});
    });
    test('目录名含空格', () {
      final r = rewriteImages('![](../pictures/4 键键盘/1.png)');
      expect(r.markdown, '![](assets/pictures/4 键键盘/1.png)');
      expect(r.images, {'pictures/4 键键盘/1.png'});
    });
    test('外链图片不动', () {
      final r = rewriteImages('![](https://example.com/a.png)');
      expect(r.markdown, '![](https://example.com/a.png)');
      expect(r.images, isEmpty);
    });
    test('同一图片去重', () {
      final r = rewriteImages(
          '![](../pictures/a/1.png)\n\n![](../pictures/a/1.png)');
      expect(r.images.length, 1);
    });
  });
}
