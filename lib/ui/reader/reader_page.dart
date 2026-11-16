import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_highlight/themes/a11y-light.dart';
import 'package:markdown_widget/markdown_widget.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../content/article_index.dart';
import '../../data/library_notifier.dart';
import '../../data/library_store.dart';
import '../../data/models.dart';

class ReaderPage extends StatefulWidget {
  final Article article;
  final AssetBundle bundle;
  final LibraryStore store;
  final LibraryNotifier notifier;
  const ReaderPage(
      {super.key,
      required this.article,
      required this.bundle,
      required this.store,
      required this.notifier});

  @override
  State<ReaderPage> createState() => ReaderPageState();
}

class ReaderPageState extends State<ReaderPage> {
  late MarkdownGenerator _generator;
  List<Widget> _content = const [];

  final _controller = ScrollController();
  ReadProgress? _restoring;
  DateTime _lastSave = DateTime.fromMillisecondsSinceEpoch(0);
  bool _isRead = false;

  @visibleForTesting
  ScrollController get scrollControllerForTest => _controller;

  MarkdownConfig get _config => MarkdownConfig(configs: [
        PreConfig(theme: a11yLightTheme),
        LinkConfig(
            onTap: (url) =>
                launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication)),
      ]);

  @override
  void initState() {
    super.initState();
    _generator = MarkdownGenerator();
    _load();
  }

  Future<void> _load() async {
    final md = await loadArticleMd(widget.article.id, bundle: widget.bundle);
    final saved = await widget.store.getProgress(widget.article.id);
    if (!mounted) return;
    setState(() {
      _content = _generator.buildWidgets(md, config: _config);
      _restoring = saved;
      _isRead = saved?.isRead ?? false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final max = _controller.position.maxScrollExtent;
      final ratio = _restoring?.scrollRatio ?? 0;
      if (ratio > 0 && max > 0) {
        _controller.jumpTo((ratio * max).clamp(0, max));
      }
      _controller.addListener(_onScroll);
    });
  }

  void _onScroll() {
    final max = _controller.position.maxScrollExtent;
    if (max <= 0) return;
    final ratio = (_controller.offset / max).clamp(0.0, 1.0);
    if (ratio >= 0.95 && !_isRead) {
      _isRead = true;
      widget.notifier.bump();
    }
    final now = DateTime.now();
    if (now.difference(_lastSave) >= const Duration(seconds: 2)) {
      _lastSave = now;
      widget.store.saveProgress(widget.article.id, ratio, _isRead);
    }
  }

  @override
  void dispose() {
    if (_controller.hasClients && _controller.position.maxScrollExtent > 0) {
      final ratio = (_controller.offset / _controller.position.maxScrollExtent)
          .clamp(0.0, 1.0);
      widget.store.saveProgress(widget.article.id, ratio, _isRead);
      widget.notifier.bump();
    }
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.article.title)),
      body: _content.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : SelectionArea(
              child: SingleChildScrollView(
                controller: _controller,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: _content,
                ),
              ),
            ),
    );
  }
}
