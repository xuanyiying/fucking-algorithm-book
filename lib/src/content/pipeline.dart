class ChapterInfo {
  final int number;
  final String name;
  const ChapterInfo(this.number, this.name);
}

class ArticleMeta {
  final int order;
  final String title;
  final String fileName;
  const ArticleMeta(this.order, this.title, this.fileName);
}

ChapterInfo? parseChapterDir(String dirName) {
  final m = RegExp(r'^第(\d+)章-(.+)$').firstMatch(dirName);
  if (m == null) return null;
  return ChapterInfo(int.parse(m.group(1)!), m.group(2)!);
}

ArticleMeta? parseArticleFile(String fileName) {
  if (!fileName.endsWith('.md')) return null;
  final base = fileName.substring(0, fileName.length - 3);
  final m = RegExp(r'^(\d+)\.(\d+)\s*-\s*(.+?)\s*$').firstMatch(base);
  if (m == null) return null;
  return ArticleMeta(int.parse(m.group(2)!), m.group(3)!, fileName);
}

List<String> sortArticleNames(List<String> names) {
  final parsed = names.map((n) => (n, parseArticleFile(n))).toList();
  parsed.sort((a, b) {
    final oa = a.$2?.order ?? 9999;
    final ob = b.$2?.order ?? 9999;
    return oa.compareTo(ob);
  });
  return parsed.map((e) => e.$1).toList();
}
