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

String cleanArticle(String raw) {
  final lines = raw.split('\n');
  final out = <String>[];
  var i = 0;
  var titleRemoved = false;
  var removingNotice = false;
  while (i < lines.length) {
    final line = lines[i];
    if (line.contains("<p align='center'") || line.contains('<p align="center"')) {
      while (i < lines.length && !lines[i].contains('</p>')) {
        i++;
      }
      i++;
      continue;
    }
    if (RegExp(r'^相关推荐[：:]').hasMatch(line)) {
      i++;
      while (i < lines.length && RegExp(r'^\s*\*').hasMatch(lines[i])) {
        i++;
      }
      continue;
    }
    if (RegExp(r'^通知[：:]').hasMatch(line)) {
      removingNotice = true;
      i++;
      continue;
    }
    if (removingNotice) {
      if (line.trim().isEmpty) removingNotice = false;
      i++;
      continue;
    }
    if (!titleRemoved && RegExp(r'^\s*# ').hasMatch(line)) {
      titleRemoved = true;
      i++;
      continue;
    }
    out.add(line);
    i++;
  }
  // 开头空行与孤儿分隔线（原相关推荐块后的 ---）
  while (out.isNotEmpty &&
      (out.first.trim().isEmpty ||
          RegExp(r'^\s*(-{3,}|\*{3,}|_{3,})\s*$').hasMatch(out.first))) {
    out.removeAt(0);
  }
  return out.join('\n');
}
