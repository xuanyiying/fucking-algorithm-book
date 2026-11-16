import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/library_notifier.dart';
import '../../data/library_store.dart';

class BookmarksPage extends StatelessWidget {
  final LibraryStore store;
  final LibraryNotifier notifier;
  final AssetBundle bundle;
  const BookmarksPage(
      {super.key,
      required this.store,
      required this.notifier,
      required this.bundle});

  @override
  Widget build(BuildContext context) =>
      const Center(child: Text('书签（后续任务实现）'));
}
