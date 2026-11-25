import 'package:flutter/material.dart';

import '../../content/article_index.dart';
import '../../data/library_notifier.dart';
import '../../data/library_store.dart';
import '../../data/settings_notifier.dart';
import '../reader/reader_page.dart';

class ChapterPage extends StatelessWidget {
  final Chapter chapter;
  final AssetBundle bundle;
  final LibraryStore store;
  final LibraryNotifier notifier;
  final SettingsNotifier? settings;
  const ChapterPage(
      {super.key,
      required this.chapter,
      required this.bundle,
      required this.store,
      required this.notifier,
      this.settings});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
        listenable: notifier,
        builder: (context, _) => FutureBuilder(
            future: () async {
              final read = <String, bool>{};
              final marked = <String, bool>{};
              for (final a in chapter.articles) {
                final p = await store.getProgress(a.id);
                read[a.id] = p?.isRead ?? false;
                marked[a.id] = await store.isBookmarked(a.id);
              }
              return {'read': read, 'marked': marked};
            }(),
            builder: (context, snap) {
              final read = snap.data?['read'] ?? <String, bool>{};
              final marked = snap.data?['marked'] ?? <String, bool>{};
              return Scaffold(
                appBar: AppBar(title: Text(chapter.name)),
                body: ListView(
                  children: [
                    for (final a in chapter.articles)
                      ListTile(
                        leading: Icon(
                            read[a.id] == true
                                ? Icons.check_circle
                                : Icons.circle_outlined,
                            size: 20),
                        title: Text(a.title),
                        trailing: marked[a.id] == true
                            ? const Icon(Icons.bookmark, size: 20)
                            : null,
                        onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) => ReaderPage(
                                    article: a,
                                    bundle: bundle,
                                    store: store,
                                    notifier: notifier,
                                    settings: settings))),
                      ),
                  ],
                ),
              );
            }));
  }
}
