import 'package:flutter/material.dart';

import '../../content/article_index.dart';
import '../../content/search_index.dart';
import '../../data/library_notifier.dart';
import '../../data/library_store.dart';
import '../../data/settings_notifier.dart';
import '../reader/reader_page.dart';

class SearchPage extends StatefulWidget {
  final AssetBundle bundle;
  final LibraryStore store;
  final LibraryNotifier notifier;
  final SettingsNotifier? settings;
  const SearchPage(
      {super.key,
      required this.bundle,
      required this.store,
      required this.notifier,
      this.settings});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _controller = TextEditingController();
  ArticleSearch? _index;
  String _query = '';
  List<SearchHit> _hits = const [];

  @override
  void initState() {
    super.initState();
    ArticleSearch.build(bundle: widget.bundle).then((index) {
      if (!mounted) return;
      setState(() {
        _index = index;
        _hits = index.search(_query);
      });
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String q) {
    setState(() {
      _query = q;
      _hits = _index?.search(q) ?? const [];
    });
  }

  void _open(Article article) {
    Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ReaderPage(
            article: article,
            bundle: widget.bundle,
            store: widget.store,
            notifier: widget.notifier,
            settings: widget.settings,
            highlightQuery: _query.trim())));
  }

  @override
  Widget build(BuildContext context) {
    final highlight = Theme.of(context).colorScheme.tertiaryContainer;
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _controller,
          autofocus: true,
          decoration: const InputDecoration(
              hintText: '搜索标题或正文…', border: InputBorder.none),
          onChanged: _onChanged,
        ),
        actions: [
          if (_query.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.clear),
              onPressed: () {
                _controller.clear();
                _onChanged('');
              },
            ),
        ],
      ),
      body: _index == null
          ? const Center(child: CircularProgressIndicator())
          : _query.trim().isEmpty
              ? const Center(child: Text('输入关键词搜索全书'))
              : _hits.isEmpty
                  ? Center(child: Text('没有找到「$_query」'))
                  : ListView.builder(
                      itemCount: _hits.length,
                      itemBuilder: (context, i) {
                        final hit = _hits[i];
                        return ListTile(
                          title: _highlighted(hit.article.title, highlight,
                              const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: hit.snippet.isEmpty
                              ? null
                              : _highlighted(hit.snippet, highlight,
                                  DefaultTextStyle.of(context).style),
                          onTap: () => _open(hit.article),
                        );
                      },
                    ),
    );
  }

  Widget _highlighted(String text, Color color, TextStyle base) {
    return Text.rich(TextSpan(
        children: [
      for (final (segment, match) in querySegments(text, _query))
        TextSpan(
            text: segment,
            style: match ? base.copyWith(backgroundColor: color) : base),
    ]));
  }
}