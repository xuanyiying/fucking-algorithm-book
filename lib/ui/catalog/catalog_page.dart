import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../content/article_index.dart';
import '../../data/library_notifier.dart';
import '../../data/library_store.dart';
import '../../data/models.dart';
import '../reader/reader_page.dart';
import 'chapter_page.dart';

class CatalogPage extends StatelessWidget {
  final AssetBundle bundle;
  final LibraryStore store;
  final LibraryNotifier notifier;
  const CatalogPage(
      {super.key,
      required this.bundle,
      required this.store,
      required this.notifier});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
        listenable: notifier,
        builder: (context, _) => FutureBuilder(
            future:
                Future.wait([loadChapters(bundle: bundle), store.latestRead()]),
            builder: (context, snap) {
              if (!snap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final chapters = snap.data![0] as List<Chapter>;
              final latest = snap.data![1] as ReadProgress?;
              return ListView(
                children: [
                  if (latest != null)
                    _ContinueCard(
                        latest: latest,
                        chapters: chapters,
                        bundle: bundle,
                        store: store,
                        notifier: notifier),
                  for (final c in chapters)
                    ListTile(
                      leading: Text('第${c.number}章',
                          style:
                              const TextStyle(fontWeight: FontWeight.bold)),
                      title: Text(c.name),
                      subtitle: Text('${c.articles.length} 篇'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => ChapterPage(
                              chapter: c,
                              bundle: bundle,
                              store: store,
                              notifier: notifier))),
                    ),
                ],
              );
            }));
  }
}

class _ContinueCard extends StatelessWidget {
  final ReadProgress latest;
  final List<Chapter> chapters;
  final AssetBundle bundle;
  final LibraryStore store;
  final LibraryNotifier notifier;
  const _ContinueCard({
    required this.latest,
    required this.chapters,
    required this.bundle,
    required this.store,
    required this.notifier,
  });

  Article? _find() {
    for (final c in chapters) {
      for (final a in c.articles) {
        if (a.id == latest.articleId) return a;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final article = _find();
    if (article == null) return const SizedBox.shrink();
    return Card(
      margin: const EdgeInsets.all(12),
      child: ListTile(
        leading: const Icon(Icons.play_circle_outline),
        title: const Text('继续阅读'),
        subtitle: Text(
            '${article.title}（${(latest.scrollRatio * 100).toStringAsFixed(0)}%）'),
        onTap: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => ReaderPage(
                article: article,
                bundle: bundle,
                store: store,
                notifier: notifier))),
      ),
    );
  }
}
