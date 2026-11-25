import 'package:flutter/material.dart';

import '../../content/article_index.dart';
import '../../data/library_notifier.dart';
import '../../data/library_store.dart';
import '../../data/models.dart';
import '../../data/settings_notifier.dart';
import '../reader/reader_page.dart';

class BookmarksPage extends StatelessWidget {
  final LibraryStore store;
  final LibraryNotifier notifier;
  final AssetBundle bundle;
  final SettingsNotifier? settings;
  const BookmarksPage(
      {super.key,
      required this.store,
      required this.notifier,
      required this.bundle,
      this.settings});

  void _open(BuildContext context, Article article) {
    Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ReaderPage(
            article: article,
            bundle: bundle,
            store: store,
            notifier: notifier,
            settings: settings)));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
        listenable: notifier,
        builder: (context, _) => FutureBuilder<List<dynamic>>(
            future: _loadAll(),
            builder: (ctx, snap) {
              if (!snap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final chapters = snap.data![0] as List<Chapter>;
              final marks = snap.data![1] as List<Bookmark>;
              final notes = snap.data![2] as List<Note>;
              Article? find(String id) {
                for (final c in chapters) {
                  for (final a in c.articles) {
                    if (a.id == id) return a;
                  }
                }
                return null;
              }

              final bookmarkedIds = marks.map((b) => b.articleId).toSet();
              // 未加书签但有笔记的文章也要展示，否则笔记会“消失”
              final noteOnlyIds = notes
                  .map((n) => n.articleId)
                  .where((id) => !bookmarkedIds.contains(id))
                  .toSet();
              final groupIds = [...bookmarkedIds, ...noteOnlyIds];

              return ListView(children: [
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('书签与笔记',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ),
                if (groupIds.isEmpty)
                  const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      child: Text('暂无书签与笔记')),
                for (final id in groupIds)
                  if (find(id) case final article?) ...[
                    ListTile(
                      leading: Icon(
                          bookmarkedIds.contains(id)
                              ? Icons.bookmark
                              : Icons.sticky_note_2_outlined,
                          size: 20),
                      title: Text(article.title),
                      onTap: () => _open(context, article),
                    ),
                    for (final n in notes.where((n) => n.articleId == id))
                      ListTile(
                        title: Text(n.content),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () async {
                            await store.deleteNote(n.id);
                            notifier.bump();
                          },
                        ),
                        onTap: () => _open(context, article),
                      ),
                  ],
              ]);
            }));
  }

  Future<List<dynamic>> _loadAll() => Future.wait([
        loadChapters(bundle: bundle),
        store.bookmarks(),
        store.allNotes(),
      ]);
}