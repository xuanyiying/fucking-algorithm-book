import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/library_notifier.dart';
import '../data/library_store.dart';
import '../data/settings_notifier.dart';
import 'bookmarks/bookmarks_page.dart';
import 'catalog/catalog_page.dart';

class RootShell extends StatelessWidget {
  final AssetBundle bundle;
  final LibraryStore store;
  final LibraryNotifier notifier;
  final SettingsNotifier settings;
  // rootBundle 不是 const，不能作默认参数值，用可空参数 + 初始化列表
  RootShell(
      {super.key,
      AssetBundle? bundle,
      required this.store,
      required this.notifier,
      required this.settings})
      : bundle = bundle ?? rootBundle;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        body: TabBarView(children: [
          CatalogPage(
              bundle: bundle,
              store: store,
              notifier: notifier,
              settings: settings),
          BookmarksPage(
              store: store,
              notifier: notifier,
              bundle: bundle,
              settings: settings),
        ]),
        bottomNavigationBar:
            const TabBar(tabs: [Tab(text: '目录'), Tab(text: '书签')]),
      ),
    );
  }
}