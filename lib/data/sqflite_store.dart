import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'library_store.dart';
import 'models.dart';

class SqfliteLibraryStore implements LibraryStore {
  final bool inMemory;
  Database? _db;

  SqfliteLibraryStore({this.inMemory = false});

  @override
  Future<void> init() async {
    final options = OpenDatabaseOptions(
        version: 2, onCreate: _onCreate, onUpgrade: _onUpgrade);
    _db = inMemory
        ? await databaseFactory.openDatabase(inMemoryDatabasePath,
            options: options)
        : await databaseFactory.openDatabase(
            p.join(await databaseFactory.getDatabasesPath(), 'algo_book.db'),
            options: options,
          );
  }

  static const _settingsTable = '''
      CREATE TABLE settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )''';

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE progress (
        article_id TEXT PRIMARY KEY,
        scroll_ratio REAL NOT NULL,
        is_read INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )''');
    await db.execute('''
      CREATE TABLE bookmarks (
        article_id TEXT PRIMARY KEY,
        created_at INTEGER NOT NULL
      )''');
    await db.execute('''
      CREATE TABLE notes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        article_id TEXT NOT NULL,
        content TEXT NOT NULL,
        created_at INTEGER NOT NULL
      )''');
    await db.execute(_settingsTable);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) await db.execute(_settingsTable);
  }

  Database get _d => _db!;

  Future<void> close() => _d.close();

  @override
  Future<ReadProgress?> getProgress(String articleId) async {
    if (_db == null) return null;
    final rows = await _d.query('progress',
        where: 'article_id = ?', whereArgs: [articleId], limit: 1);
    if (rows.isEmpty) return null;
    final r = rows.first;
    return ReadProgress(r['article_id'] as String, r['scroll_ratio'] as double,
        (r['is_read'] as int) == 1, r['updated_at'] as int);
  }

  @override
  Future<void> saveProgress(
      String articleId, double scrollRatio, bool isRead) async {
    if (_db == null) return;
    await _d.insert(
        'progress',
        {
          'article_id': articleId,
          'scroll_ratio': scrollRatio,
          'is_read': isRead ? 1 : 0,
          'updated_at': DateTime.now().millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<ReadProgress?> latestRead() async {
    if (_db == null) return null;
    final rows =
        await _d.query('progress', orderBy: 'updated_at DESC', limit: 1);
    if (rows.isEmpty) return null;
    final r = rows.first;
    return ReadProgress(r['article_id'] as String, r['scroll_ratio'] as double,
        (r['is_read'] as int) == 1, r['updated_at'] as int);
  }

  @override
  Future<bool> isBookmarked(String articleId) async {
    if (_db == null) return false;
    final rows = await _d.query('bookmarks',
        where: 'article_id = ?', whereArgs: [articleId], limit: 1);
    return rows.isNotEmpty;
  }

  @override
  Future<void> toggleBookmark(String articleId) async {
    if (_db == null) return;
    if (await isBookmarked(articleId)) {
      await _d
          .delete('bookmarks', where: 'article_id = ?', whereArgs: [articleId]);
    } else {
      await _d.insert('bookmarks', {
        'article_id': articleId,
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });
    }
  }

  @override
  Future<List<Bookmark>> bookmarks() async {
    if (_db == null) return const [];
    final rows = await _d.query('bookmarks', orderBy: 'created_at DESC');
    return rows
        .map((r) => Bookmark(r['article_id'] as String, r['created_at'] as int))
        .toList();
  }

  @override
  Future<List<Note>> notesFor(String articleId) async {
    if (_db == null) return const [];
    final rows = await _d.query('notes',
        where: 'article_id = ?', whereArgs: [articleId], orderBy: 'id DESC');
    return rows
        .map((r) => Note(r['id'] as int, r['article_id'] as String,
            r['content'] as String, r['created_at'] as int))
        .toList();
  }

  @override
  Future<List<Note>> allNotes() async {
    if (_db == null) return const [];
    final rows = await _d.query('notes', orderBy: 'id DESC');
    return rows
        .map((r) => Note(r['id'] as int, r['article_id'] as String,
            r['content'] as String, r['created_at'] as int))
        .toList();
  }

  @override
  Future<void> addNote(String articleId, String content) async {
    if (_db == null) return;
    await _d.insert('notes', {
      'article_id': articleId,
      'content': content,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  @override
  Future<void> deleteNote(int id) async {
    if (_db == null) return;
    await _d.delete('notes', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<String?> getSetting(String key) async {
    if (_db == null) return null;
    final rows = await _d
        .query('settings', where: 'key = ?', whereArgs: [key], limit: 1);
    return rows.isEmpty ? null : rows.first['value'] as String;
  }

  @override
  Future<void> setSetting(String key, String value) async {
    if (_db == null) return;
    await _d.insert('settings', {'key': key, 'value': value},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }
}
