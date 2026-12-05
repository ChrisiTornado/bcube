import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// The small Markdown subset studio descriptions use, rendered like the web app's
/// MarkdownPipe: paragraphs (blank line), `- `/`* ` bullet lists, `**bold**`/`__bold__`,
/// `*italic*`/`_italic_`. Everything else is plain text.
class MarkdownText extends StatelessWidget {
  const MarkdownText(this.markdown, {super.key, this.style = BcubeTextStyles.body});

  final String markdown;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final blocks = parseMarkdownBlocks(markdown);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (index, block) in blocks.indexed) ...[
          if (index > 0) const SizedBox(height: BcubeSpacing.sm),
          switch (block) {
            MarkdownParagraph(:final lines) => Text.rich(TextSpan(children: _inline(lines.join('\n'))), style: style),
            MarkdownList(:final items) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final item in items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('•  ', style: style.copyWith(color: BcubeColors.accent)),
                        Expanded(
                          child: Text.rich(TextSpan(children: _inline(item)), style: style),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          },
        ],
      ],
    );
  }

  List<InlineSpan> _inline(String text) => [
    for (final run in parseMarkdownInline(text))
      TextSpan(
        text: run.text,
        style: TextStyle(
          fontWeight: run.bold ? FontWeight.w700 : null,
          fontStyle: run.italic ? FontStyle.italic : null,
        ),
      ),
  ];
}

sealed class MarkdownBlock {}

class MarkdownParagraph extends MarkdownBlock {
  MarkdownParagraph(this.lines);

  final List<String> lines;
}

class MarkdownList extends MarkdownBlock {
  MarkdownList(this.items);

  final List<String> items;
}

final _bullet = RegExp(r'^[-*]\s+');

List<MarkdownBlock> parseMarkdownBlocks(String markdown) {
  final blocks = <MarkdownBlock>[];
  var paragraph = <String>[];
  var items = <String>[];
  void flushParagraph() {
    if (paragraph.isNotEmpty) blocks.add(MarkdownParagraph(paragraph));
    paragraph = [];
  }

  void flushList() {
    if (items.isNotEmpty) blocks.add(MarkdownList(items));
    items = [];
  }

  for (final raw in markdown.split(RegExp(r'\r?\n'))) {
    final line = raw.trim();
    if (line.isEmpty) {
      flushParagraph();
      flushList();
    } else if (_bullet.hasMatch(line)) {
      flushParagraph();
      items.add(line.replaceFirst(_bullet, ''));
    } else {
      flushList();
      paragraph.add(line);
    }
  }
  flushParagraph();
  flushList();
  return blocks;
}

typedef MarkdownRun = ({String text, bool bold, bool italic});

final _inlinePattern = RegExp(r'\*\*(.+?)\*\*|__(.+?)__|\*(.+?)\*|_(.+?)_');

/// Bold first, then italic, matched left to right (same precedence as the web pipe).
List<MarkdownRun> parseMarkdownInline(String text) {
  final runs = <MarkdownRun>[];
  var position = 0;
  for (final match in _inlinePattern.allMatches(text)) {
    if (match.start > position) runs.add((text: text.substring(position, match.start), bold: false, italic: false));
    final bold = match[1] ?? match[2];
    runs.add((text: bold ?? (match[3] ?? match[4])!, bold: bold != null, italic: bold == null));
    position = match.end;
  }
  if (position < text.length) runs.add((text: text.substring(position), bold: false, italic: false));
  return runs;
}
