import 'package:flutter/services.dart';

import 'article_index.dart';

class SearchHit {
  final Article article;
  final bool titleMatch;
  final String snippet;
  const SearchHit(this.article, this.titleMatch, this.snippet);
}

/// 把 [text] 按 [query]（大小写不敏感）切成 (片段, 是否命中) 列表，供高亮渲染。
List<(String, bool)> querySegments(String text, String query) {
  final q = query.toLowerCase();
  if (q.isEmpty) return [(text, false)];
  final lower = text.toLowerCase();
  final segments = <(String, bool)>[];
  var pos = 0;
  while (true) {
    final idx = lower.indexOf(q, pos);
    if (idx < 0) {
      if (pos < text.length) segments.add((text.substring(pos), false));
      break;
    }
    if (idx > pos) segments.add((text.substring(pos, idx), false));
    segments.add((text.substring(idx, idx + q.length), true));
    pos = idx + q.length;
  }
  return segments;
}

class ArticleSearch {
  final List<(Article, String)> _entries;
  const ArticleSearch(this._entries);

  static Future<ArticleSearch> build({AssetBundle? bundle}) async {
    final chapters = await loadChapters(bundle: bundle);
    final entries = <(Article, String)>[];
    for (final c in chapters) {
      for (final a in c.articles) {
        entries.add((a, await loadArticleMd(a.id, bundle: bundle)));
      }
    }
    return ArticleSearch(entries);
  }

  List<SearchHit> search(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    final hits = <(int, SearchHit)>[];
    for (var i = 0; i < _entries.length; i++) {
      final (article, content) = _entries[i];
      final titleMatch = article.title.toLowerCase().contains(q);
      final plain = _plainText(content);
      final idx = plain.toLowerCase().indexOf(q);
      if (!titleMatch && idx < 0) continue;
      hits.add((
        i,
        SearchHit(article, titleMatch,
            idx < 0 ? _leading(plain) : _around(plain, idx, q.length))
      ));
    }
    hits.sort((a, b) {
      if (a.$2.titleMatch != b.$2.titleMatch) return a.$2.titleMatch ? -1 : 1;
      return a.$1.compareTo(b.$1);
    });
    return hits.map((h) => h.$2).toList();
  }

  static String _plainText(String md) => md
      .replaceAll(RegExp(r'!\[[^\]]*\]\([^)]*\)'), '')
      .replaceAll(RegExp(r'\[([^\]]*)\]\([^)]*\)'), r'$1')
      .replaceAll(RegExp(r'[#*`>]'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  static String _leading(String plain) =>
      plain.length <= 60 ? plain : '${plain.substring(0, 60)}…';

  static String _around(String plain, int start, int len) {
    final from = (start - 25).clamp(0, plain.length);
    final to = (start + len + 35).clamp(0, plain.length);
    final prefix = from > 0 ? '…' : '';
    final suffix = to < plain.length ? '…' : '';
    return '$prefix${plain.substring(from, to)}$suffix';
  }
}