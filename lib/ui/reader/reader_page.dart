import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:markdown/markdown.dart' as m;
import 'package:markdown_widget/markdown_widget.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../content/article_index.dart';
import '../../content/search_index.dart';
import '../../data/library_notifier.dart';
import '../../data/library_store.dart';
import '../../data/models.dart';
import '../../data/settings_notifier.dart';
import '../settings/settings_sheet.dart';

class ReaderPage extends StatefulWidget {
  final Article article;
  final AssetBundle bundle;
  final LibraryStore store;
  final LibraryNotifier notifier;
  final SettingsNotifier? settings;
  final String? highlightQuery;
  const ReaderPage({
    super.key,
    required this.article,
    required this.bundle,
    required this.store,
    required this.notifier,
    this.settings,
    this.highlightQuery,
  });

  @override
  State<ReaderPage> createState() => ReaderPageState();
}

class ReaderPageState extends State<ReaderPage> {
  String? _md;
  List<Widget> _content = const [];
  Brightness? _brightness;
  Article? _prev;
  Article? _next;

  final _controller = ScrollController();
  ReadProgress? _restoring;
  DateTime _lastSave = DateTime.fromMillisecondsSinceEpoch(0);
  bool _isRead = false;
  bool _bookmarked = false;

  @visibleForTesting
  ScrollController get scrollControllerForTest => _controller;

  @override
  void initState() {
    super.initState();
    _load();
  }

  MarkdownConfig _configFor(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final pre = (dark ? PreConfig.darkConfig : const PreConfig()).copy(
      wrapper: _codeWrapper,
    );
    return MarkdownConfig(
      configs: [
        pre,
        LinkConfig(
          onTap: (url) =>
              launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
        ),
        if (dark) ...[
          HrConfig.darkConfig,
          H1Config.darkConfig,
          H2Config.darkConfig,
          H3Config.darkConfig,
          H4Config.darkConfig,
          H5Config.darkConfig,
          H6Config.darkConfig,
          PConfig.darkConfig,
          CodeConfig.darkConfig,
          BlockquoteConfig.darkConfig,
        ],
      ],
    );
  }

  Widget _codeWrapper(Widget child, String text, String language) {
    return Stack(
      children: [
        child,
        Positioned(
          top: 0,
          right: 0,
          child: IconButton(
            icon: const Icon(Icons.copy, size: 18),
            tooltip: '复制代码',
            onPressed: () {
              Clipboard.setData(ClipboardData(text: text));
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(const SnackBar(content: Text('已复制')));
            },
          ),
        ),
      ],
    );
  }

  void _rebuildContent() {
    final brightness = Theme.of(context).brightness;
    _brightness = brightness;
    final query = widget.highlightQuery;
    final TextNodeGenerator? textGenerator = query == null || query.isEmpty
        ? null
        : (node, config, visitor) {
            if (node is! m.Text) return null;
            return _HighlightTextNode(
              text: node.text,
              query: query,
              color: Theme.of(context).colorScheme.tertiaryContainer,
              style: config.p.textStyle,
            );
          };
    _content = _buildMarkdownWidgets(
      _md!,
      config: _configFor(brightness),
      textGenerator: textGenerator,
    );
  }

  Future<void> _load() async {
    final md = await loadArticleMd(widget.article.id, bundle: widget.bundle);
    final saved = await widget.store.getProgress(widget.article.id);
    final bookmarked = await widget.store.isBookmarked(widget.article.id);
    final chapters = await loadChapters(bundle: widget.bundle);
    if (!mounted) return;
    final all = [for (final c in chapters) ...c.articles];
    final idx = all.indexWhere((a) => a.id == widget.article.id);
    setState(() {
      _md = md;
      _rebuildContent();
      _restoring = saved;
      _isRead = saved?.isRead ?? false;
      _bookmarked = bookmarked;
      _prev = idx > 0 ? all[idx - 1] : null;
      _next = idx >= 0 && idx < all.length - 1 ? all[idx + 1] : null;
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

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final brightness = Theme.of(context).brightness;
    if (_md != null && _brightness != brightness) {
      setState(_rebuildContent);
    }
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

  Future<void> _showNotes() {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _NotesSheet(
        store: widget.store,
        notifier: widget.notifier,
        articleId: widget.article.id,
      ),
    );
  }

  void _openSibling(Article article) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => ReaderPage(
          article: article,
          bundle: widget.bundle,
          store: widget.store,
          notifier: widget.notifier,
          settings: widget.settings,
        ),
      ),
    );
  }

  Widget _readerBody(SettingsNotifier? settings) {
    Widget scaled(double scale) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(scale)),
      child: SelectionArea(
        child: SingleChildScrollView(
          controller: _controller,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: _content,
          ),
        ),
      ),
    );
    if (settings == null) return scaled(1.0);
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => scaled(settings.fontScale),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = widget.settings;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.article.title),
        actions: [
          IconButton(
            icon: Icon(_bookmarked ? Icons.bookmark : Icons.bookmark_border),
            onPressed: () async {
              await widget.store.toggleBookmark(widget.article.id);
              if (!mounted) return;
              setState(() => _bookmarked = !_bookmarked);
              widget.notifier.bump();
            },
          ),
          IconButton(icon: const Icon(Icons.note_add), onPressed: _showNotes),
          if (settings != null)
            IconButton(
              icon: const Icon(Icons.text_fields),
              tooltip: '阅读设置',
              onPressed: () => showSettingsSheet(context, settings),
            ),
        ],
      ),
      body: _content.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : _readerBody(settings),
      bottomNavigationBar: _prev == null && _next == null
          ? null
          : SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: TextButton.icon(
                      icon: const Icon(Icons.chevron_left),
                      label: const Text('上一篇'),
                      onPressed: _prev == null
                          ? null
                          : () => _openSibling(_prev!),
                    ),
                  ),
                  Expanded(
                    child: TextButton.icon(
                      icon: const Icon(Icons.chevron_right),
                      label: const Text('下一篇'),
                      onPressed: _next == null
                          ? null
                          : () => _openSibling(_next!),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

List<Widget> _buildMarkdownWidgets(
  String data, {
  required MarkdownConfig config,
  TextNodeGenerator? textGenerator,
}) {
  final document = m.Document(
    extensionSet: m.ExtensionSet.gitHubFlavored,
    encodeHtml: false,
  );
  final nodes = document.parseLines(
    data.split(WidgetVisitor.defaultSplitRegExp),
  );
  final spans = WidgetVisitor(
    config: config,
    textGenerator: textGenerator,
  ).visit(nodes);
  const margin = EdgeInsets.symmetric(vertical: 8);
  final widgets = <Widget>[];
  for (var i = 0; i < spans.length;) {
    final codeGroup = _takeCodeTabGroup(spans, i);
    if (codeGroup != null) {
      widgets.add(
        Padding(
          padding: margin,
          child: _CodeTabs(blocks: codeGroup),
        ),
      );
      i += codeGroup.length;
      continue;
    }
    final span = spans[i++];
    widgets.add(Padding(padding: margin, child: Text.rich(span.build())));
  }
  return widgets;
}

List<CodeBlockNode>? _takeCodeTabGroup(List<SpanNode> spans, int start) {
  final first = _unwrapCodeBlock(spans[start]);
  if (first is! CodeBlockNode) return null;
  final firstLanguage = _codeLanguage(first);
  if (firstLanguage.isEmpty) return null;

  final blocks = <CodeBlockNode>[first];
  final languages = <String>{firstLanguage};
  for (var i = start + 1; i < spans.length; i++) {
    final node = _unwrapCodeBlock(spans[i]);
    if (node is! CodeBlockNode) break;
    final language = _codeLanguage(node);
    if (language.isEmpty || !languages.add(language)) break;
    blocks.add(node);
  }
  return blocks.length > 1 ? blocks : null;
}

SpanNode _unwrapCodeBlock(SpanNode span) {
  if (span is ConcreteElementNode &&
      span.children.length == 1 &&
      span.children.first is CodeBlockNode) {
    return span.children.first;
  }
  return span;
}

String _codeLanguage(CodeBlockNode node) {
  final children = node.element.children;
  if (children == null || children.isEmpty) return '';
  final code = children.first;
  if (code is! m.Element) return '';
  final className = code.attributes['class'] ?? '';
  final match = RegExp(r'(?:^|\s)language-([^\s]+)').firstMatch(className);
  return _normalizeLanguage(match?.group(1) ?? '');
}

String _normalizeLanguage(String language) {
  final value = language.toLowerCase().trim();
  return switch (value) {
    'py' => 'python',
    'js' => 'javascript',
    'ts' => 'typescript',
    'golang' => 'go',
    'c++' => 'cpp',
    'c#' => 'csharp',
    'shell' || 'sh' => 'bash',
    'yml' => 'yaml',
    _ => value,
  };
}

String _languageLabel(String language) => switch (language) {
  'java' => 'Java',
  'python' => 'Python',
  'go' => 'Go',
  'javascript' => 'JavaScript',
  'typescript' => 'TypeScript',
  'c' => 'C',
  'cpp' => 'C++',
  'csharp' => 'C#',
  'kotlin' => 'Kotlin',
  'rust' => 'Rust',
  'swift' => 'Swift',
  'dart' => 'Dart',
  'ruby' => 'Ruby',
  'php' => 'PHP',
  'sql' => 'SQL',
  'bash' || 'shell' || 'sh' => 'Shell',
  'json' => 'JSON',
  'yaml' || 'yml' => 'YAML',
  'html' => 'HTML',
  'css' => 'CSS',
  '' => 'Code',
  _ => '${language[0].toUpperCase()}${language.substring(1)}',
};

class _CodeTabs extends StatefulWidget {
  final List<CodeBlockNode> blocks;

  const _CodeTabs({required this.blocks});

  @override
  State<_CodeTabs> createState() => _CodeTabsState();
}

class _CodeTabsState extends State<_CodeTabs>
    with SingleTickerProviderStateMixin {
  late final TabController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TabController(length: widget.blocks.length, vsync: this);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TabBar(
          controller: _controller,
          isScrollable: true,
          onTap: (_) => setState(() {}),
          tabs: [
            for (final block in widget.blocks)
              Tab(text: _languageLabel(_codeLanguage(block))),
          ],
        ),
        _buildCode(widget.blocks[_controller.index]),
      ],
    );
  }

  Widget _buildCode(CodeBlockNode block) {
    final span = block.build();
    return span is WidgetSpan ? span.child : Text.rich(span);
  }
}

class _HighlightTextNode extends SpanNode {
  final String text;
  final String query;
  final Color color;
  _HighlightTextNode({
    required this.text,
    required this.query,
    required this.color,
    TextStyle? style,
  }) {
    this.style = style ?? const TextStyle();
  }

  @override
  InlineSpan build() {
    final base = style?.merge(parentStyle) ?? const TextStyle();
    return TextSpan(
      children: [
        for (final (segment, match) in querySegments(text, query))
          TextSpan(
            text: segment,
            style: match ? base.copyWith(backgroundColor: color) : base,
          ),
      ],
    );
  }
}

class _NotesSheet extends StatefulWidget {
  final LibraryStore store;
  final LibraryNotifier notifier;
  final String articleId;
  const _NotesSheet({
    required this.store,
    required this.notifier,
    required this.articleId,
  });

  @override
  State<_NotesSheet> createState() => _NotesSheetState();
}

class _NotesSheetState extends State<_NotesSheet> {
  final _controller = TextEditingController();
  List<Note> _notes = const [];

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final notes = await widget.store.notesFor(widget.articleId);
    if (!mounted) return;
    setState(() => _notes = notes);
  }

  Future<void> _save() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    await widget.store.addNote(widget.articleId, text);
    widget.notifier.bump();
    _controller.clear();
    await _refresh();
  }

  Future<void> _delete(Note n) async {
    await widget.store.deleteNote(n.id);
    widget.notifier.bump();
    await _refresh();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        left: 16,
        right: 16,
        top: 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: _notes.isEmpty
                ? const Padding(padding: EdgeInsets.all(8), child: Text('暂无笔记'))
                : ListView(
                    shrinkWrap: true,
                    children: [
                      for (final n in _notes)
                        ListTile(
                          title: Text(n.content),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => _delete(n),
                          ),
                        ),
                    ],
                  ),
          ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  decoration: const InputDecoration(hintText: '记点什么…'),
                  autofocus: true,
                ),
              ),
              TextButton(onPressed: _save, child: const Text('保存')),
            ],
          ),
        ],
      ),
    );
  }
}
