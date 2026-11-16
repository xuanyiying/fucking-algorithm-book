import 'dart:convert';

import 'package:flutter/services.dart';

class Article {
  final int order;
  final String title;
  final String id;
  const Article(this.order, this.title, this.id);
}

class Chapter {
  final int number;
  final String name;
  final List<Article> articles;
  const Chapter(this.number, this.name, this.articles);
}

List<Chapter> parseIndexJson(String raw) {
  final map = jsonDecode(raw) as Map<String, dynamic>;
  final chapters = (map['chapters'] as List).map((c) {
    final articles = (c['articles'] as List)
        .map((a) =>
            Article(a['order'] as int, a['title'] as String, a['id'] as String))
        .toList();
    return Chapter(c['number'] as int, c['name'] as String, articles);
  }).toList();
  chapters.sort((a, b) => a.number.compareTo(b.number));
  return chapters;
}

Future<List<Chapter>> loadChapters({AssetBundle? bundle}) async =>
    parseIndexJson(
        await (bundle ?? rootBundle).loadString('assets/content/index.json'));

Future<String> loadArticleMd(String articleId, {AssetBundle? bundle}) async =>
    (bundle ?? rootBundle).loadString('assets/content/$articleId');
