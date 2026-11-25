import 'models.dart';

abstract class LibraryStore {
  Future<void> init();
  Future<ReadProgress?> getProgress(String articleId);
  Future<void> saveProgress(String articleId, double scrollRatio, bool isRead);
  Future<ReadProgress?> latestRead();
  Future<bool> isBookmarked(String articleId);
  Future<void> toggleBookmark(String articleId);
  Future<List<Bookmark>> bookmarks();
  Future<List<Note>> notesFor(String articleId);
  Future<List<Note>> allNotes();
  Future<void> addNote(String articleId, String content);
  Future<void> deleteNote(int id);
  Future<String?> getSetting(String key);
  Future<void> setSetting(String key, String value);
}
