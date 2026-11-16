import 'package:flutter/material.dart';

import '../../content/article_index.dart';
import '../../data/library_notifier.dart';
import '../../data/library_store.dart';
import '../../data/models.dart';
import '../reader/reader_page.dart';

class BookmarksPage extends StatelessWidget {
  final LibraryStore store;
  final LibraryNotifier notifier;
  final AssetBundle bundle;
  const BookmarksPage(
      {super.key,
      required this.store,
      required this.notifier,
      required this.bundle});

  void _open(BuildContext context, Article article) {
    Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ReaderPage(
            article: article,
            bundle: bundle,
            store: store,
            notifier: notifier)));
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

              return ListView(children: [
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('书签与笔记',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ),
                if (marks.isEmpty)
                  const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      child: Text('暂无书签')),
                for (final b in marks)
                  if (find(b.articleId) case final article?) ...[
                    ListTile(
                      leading: const Icon(Icons.bookmark, size: 20),
                      title: Text(article.title),
                      onTap: () => _open(context, article),
                    ),
                    for (final n
                        in notes.where((n) => n.articleId == b.articleId))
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
        () async {
          final marks = await store.bookmarks();
          final all = <Note>[];
          for (final b in marks) {
            all.addAll(await store.notesFor(b.articleId));
          }
          return all;
        }(),
      ]);
}
