import 'package:flutter/material.dart';

import 'data/library_notifier.dart';
import 'data/library_store.dart';
import 'data/settings_notifier.dart';
import 'data/sqflite_store.dart';
import 'ui/root_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final store = SqfliteLibraryStore();
  runApp(AlgorithmBookApp(
    store: store,
    notifier: LibraryNotifier(),
    settings: SettingsNotifier(store),
  ));
}

class AlgorithmBookApp extends StatefulWidget {
  final LibraryStore store;
  final LibraryNotifier notifier;
  final SettingsNotifier settings;
  const AlgorithmBookApp(
      {super.key,
      required this.store,
      required this.notifier,
      required this.settings});

  @override
  State<AlgorithmBookApp> createState() => _AlgorithmBookAppState();
}

class _AlgorithmBookAppState extends State<AlgorithmBookApp> {
  @override
  void initState() {
    super.initState();
    // 初始化失败也照常 bump：降级为无用户数据，阅读功能不受影响
    widget.store.init().then((_) {
      widget.notifier.bump();
      return widget.settings.load();
    }).catchError((_) {
      widget.notifier.bump();
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.settings,
      builder: (context, _) => MaterialApp(
        title: '算法书',
        theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
        darkTheme: ThemeData(
            colorSchemeSeed: Colors.indigo,
            brightness: Brightness.dark,
            useMaterial3: true),
        themeMode: widget.settings.themeMode,
        home: RootShell(
            store: widget.store,
            notifier: widget.notifier,
            settings: widget.settings),
      ),
    );
  }
}