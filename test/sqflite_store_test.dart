import 'package:flutter_test/flutter_test.dart';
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

  test('init 失败时降级为默认值', () async {
    final broken = SqfliteLibraryStore(inMemory: true); // 未 init
    expect(await broken.getProgress('x'), isNull);
    expect(await broken.latestRead(), isNull);
    expect(await broken.isBookmarked('x'), isFalse);
    expect(await broken.bookmarks(), isEmpty);
    expect(await broken.notesFor('x'), isEmpty);
    await broken.saveProgress('x', 0.5, false); // 不应抛异常
    await broken.toggleBookmark('x');
    await broken.addNote('x', 'n');
    await broken.deleteNote(1);
  });
}
