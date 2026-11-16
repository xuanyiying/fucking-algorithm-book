import 'package:flutter/material.dart';
import 'package:flutter_highlight/themes/a11y-light.dart';
import 'package:markdown_widget/markdown_widget.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../content/article_index.dart';
import '../../data/library_notifier.dart';
import '../../data/library_store.dart';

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
  State<ReaderPage> createState() => _ReaderPageState();
}

class _ReaderPageState extends State<ReaderPage> {
  late MarkdownGenerator _generator;
  List<Widget> _content = const [];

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
    if (!mounted) return;
    setState(() => _content = _generator.buildWidgets(md, config: _config));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.article.title)),
      body: _content.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : SelectionArea(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: _content,
                ),
              ),
            ),
    );
  }
}
