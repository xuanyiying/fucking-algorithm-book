import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:algorithm_book_app/data/sqflite_store.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late SqfliteLibraryStore store;
  setUp(() async {
    store = SqfliteLibraryStore(inMemory: true);
    await store.init();
  });
  tearDown(() => store.close());

  test('进度保存与读取', () async {
    await store.saveProgress('a/1.md', 0.5, false);
    final p = await store.getProgress('a/1.md');
    expect(p!.scrollRatio, 0.5);
    expect(p.isRead, isFalse);
  });

  test('进度覆盖更新', () async {
    await store.saveProgress('a/1.md', 0.2, false);
    await store.saveProgress('a/1.md', 0.9, true);
    final p = await store.getProgress('a/1.md');
    expect(p!.scrollRatio, 0.9);
    expect(p.isRead, isTrue);
  });

  test('latestRead 返回最近更新的一篇', () async {
    await store.saveProgress('a.md', 0.1, false);
    await Future.delayed(const Duration(milliseconds: 10));
    await store.saveProgress('b.md', 0.3, false);
    expect((await store.latestRead())!.articleId, 'b.md');
  });

  test('书签切换', () async {
    expect(await store.isBookmarked('a.md'), isFalse);
    await store.toggleBookmark('a.md');
    expect(await store.isBookmarked('a.md'), isTrue);
    await store.toggleBookmark('a.md');
    expect(await store.isBookmarked('a.md'), isFalse);
    expect(await store.bookmarks(), isEmpty);
  });

  test('笔记增删查', () async {
    await store.addNote('a.md', '第一条');
    await store.addNote('a.md', '第二条');
    await store.addNote('b.md', '别的文章');
    var notes = await store.notesFor('a.md');
    expect(notes.length, 2);
    expect(notes.first.content, '第二条', reason: '按创建时间倒序');
    await store.deleteNote(notes.first.id);
    notes = await store.notesFor('a.md');
    expect(notes.length, 1);
  });

  test('allNotes 返回全部笔记（倒序）', () async {
    await store.addNote('a.md', '甲');
    await store.addNote('b.md', '乙');
    final notes = await store.allNotes();
    expect(notes.length, 2);
    expect(notes.first.content, '乙');
  });

  test('设置读写与覆盖', () async {
    expect(await store.getSetting('themeMode'), isNull);
    await store.setSetting('themeMode', 'dark');
    expect(await store.getSetting('themeMode'), 'dark');
    await store.setSetting('themeMode', 'light');
    expect(await store.getSetting('themeMode'), 'light');
  });

  test('v1 数据库升级到 v2 保留旧数据', () async {
    // ffi 的内存库关闭即销毁，迁移要用文件库验证
    final path =
        p.join(await databaseFactory.getDatabasesPath(), 'algo_book.db');
    await databaseFactory.deleteDatabase(path);
    final v1 = await databaseFactory.openDatabase(path,
        options: OpenDatabaseOptions(version: 1, onCreate: (db, _) async {
      await db.execute('''
        CREATE TABLE notes (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          article_id TEXT NOT NULL,
          content TEXT NOT NULL,
          created_at INTEGER NOT NULL
        )''');
    }));
    await v1.insert('notes',
        {'article_id': 'a.md', 'content': '旧笔记', 'created_at': 1});
    await v1.close();

    final upgraded = SqfliteLibraryStore();
    await upgraded.init();
    expect((await upgraded.allNotes()).single.content, '旧笔记');
    await upgraded.setSetting('fontScale', '1.2');
    expect(await upgraded.getSetting('fontScale'), '1.2');
    await upgraded.close();
    await databaseFactory.deleteDatabase(path);
  });

  test('init 失败时降级为默认值', () async {
    final broken = SqfliteLibraryStore(inMemory: true); // 未 init
    expect(await broken.getProgress('x'), isNull);
    expect(await broken.latestRead(), isNull);
    expect(await broken.isBookmarked('x'), isFalse);
    expect(await broken.bookmarks(), isEmpty);
    expect(await broken.notesFor('x'), isEmpty);
    expect(await broken.allNotes(), isEmpty);
    expect(await broken.getSetting('x'), isNull);
    await broken.saveProgress('x', 0.5, false); // 不应抛异常
    await broken.toggleBookmark('x');
    await broken.addNote('x', 'n');
    await broken.deleteNote(1);
    await broken.setSetting('x', 'v');
  });
}
