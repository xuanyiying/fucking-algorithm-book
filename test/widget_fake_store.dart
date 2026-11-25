import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'package:algorithm_book_app/content/article_index.dart';
import 'package:algorithm_book_app/data/library_store.dart';
import 'package:algorithm_book_app/data/models.dart';

class FakeLibraryStore implements LibraryStore {
  final Map<String, ReadProgress> progress = {};
  final Set<String> bookmarkIds = {};
  final Map<int, Note> notes = {};
  final Map<String, String> settings = {};
  var noteSeq = 1;

  @override
  Future<void> init() async {}

  @override
  Future<ReadProgress?> getProgress(String articleId) async =>
      progress[articleId];

  @override
  Future<void> saveProgress(
      String articleId, double scrollRatio, bool isRead) async {
    progress[articleId] = ReadProgress(articleId, scrollRatio, isRead,
        DateTime.now().millisecondsSinceEpoch);
  }

  @override
  Future<ReadProgress?> latestRead() async {
    ReadProgress? best;
    for (final p in progress.values) {
      if (best == null || p.updatedAt > best.updatedAt) best = p;
    }
    return best;
  }

  @override
  Future<bool> isBookmarked(String articleId) async =>
      bookmarkIds.contains(articleId);

  @override
  Future<void> toggleBookmark(String articleId) async =>
      bookmarkIds.contains(articleId)
          ? bookmarkIds.remove(articleId)
          : bookmarkIds.add(articleId);

  @override
  Future<List<Bookmark>> bookmarks() async =>
      bookmarkIds.map((id) => Bookmark(id, 0)).toList();

  @override
  Future<List<Note>> notesFor(String articleId) async =>
      notes.values.where((n) => n.articleId == articleId).toList();

  @override
  Future<List<Note>> allNotes() async =>
      notes.values.toList().reversed.toList();

  @override
  Future<void> addNote(String articleId, String content) async {
    notes[noteSeq] =
        Note(noteSeq++, articleId, content, DateTime.now().millisecondsSinceEpoch);
  }

  @override
  Future<void> deleteNote(int id) async => notes.remove(id);

  @override
  Future<String?> getSetting(String key) async => settings[key];

  @override
  Future<void> setSetting(String key, String value) async {
    settings[key] = value;
  }
}

class FakeIndexBundle extends CachingAssetBundle {
  final Map<String, String> files;
  FakeIndexBundle(this.files);

  @override
  Future<String> loadString(String key, {bool cache = true}) async =>
      files[key] ?? (throw FlutterError('missing asset: $key'));

  @override
  Future<ByteData> load(String key) async {
    final bytes = Uint8List.fromList(utf8.encode(await loadString(key)));
    return ByteData.sublistView(bytes);
  }
}

const testIndexRaw = '''
{"chapters": [{"number": 1, "name": "核心套路篇", "dir": "第1章-核心套路篇", "articles": [
  {"order": 1, "title": "框架思维", "file": "1.1-框架思维.md", "id": "第1章-核心套路篇/1.1-框架思维.md"},
  {"order": 2, "title": "动态规划框架", "file": "1.2-动态规划框架.md", "id": "第1章-核心套路篇/1.2-动态规划框架.md"}]}]}''';

Future<List<Chapter>> loadTestChapters() async => parseIndexJson(testIndexRaw);
