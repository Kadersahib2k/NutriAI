import 'package:flutter/material.dart';

class MarkdownTextWidget extends StatelessWidget {
  final String text;
  final TextStyle? style;

  const MarkdownTextWidget({
    super.key,
    required this.text,
    this.style,
  });

  @override
  Widget build(BuildContext context) {
    final defaultStyle = style ?? TextStyle(fontSize: 14, color: Theme.of(context).textTheme.bodyLarge?.color);
    final lines = text.split('\n');

    List<Widget> widgets = [];

    for (int i = 0; i < lines.length; i++) {
      final line = lines[i].trimRight();

      if (line.isEmpty) {
        widgets.add(const SizedBox(height: 6));
        continue;
      }

      // Headers ###
      if (line.startsWith('### ')) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 4),
            child: Text(
              line.substring(4),
              style: defaultStyle.copyWith(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).primaryColor,
              ),
            ),
          ),
        );
      } else if (line.startsWith('## ')) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 4),
            child: Text(
              line.substring(3),
              style: defaultStyle.copyWith(
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        );
      } else if (line.startsWith('# ')) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 6),
            child: Text(
              line.substring(2),
              style: defaultStyle.copyWith(
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        );
      }
      // Bullet points
      else if (line.startsWith('- ') || line.startsWith('* ') || line.startsWith('• ')) {
        final content = line.substring(2);
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(left: 6, top: 3, bottom: 3),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '• ',
                  style: defaultStyle.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                Expanded(
                  child: RichText(
                    text: _parseFormattedSpan(content, defaultStyle),
                  ),
                ),
              ],
            ),
          ),
        );
      }
      // Standard line
      else {
        widgets.add(
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: RichText(
              text: _parseFormattedSpan(line, defaultStyle),
            ),
          ),
        );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: widgets,
    );
  }

  TextSpan _parseFormattedSpan(String rawText, TextStyle baseStyle) {
    final List<InlineSpan> spans = [];
    final RegExp regExp = RegExp(r'(\*\*(.*?)\*\*|\*(.*?)\*|`(.*?)`)');

    int lastIndex = 0;

    for (final match in regExp.allMatches(rawText)) {
      if (match.start > lastIndex) {
        spans.add(TextSpan(text: rawText.substring(lastIndex, match.start)));
      }

      final matchText = match.group(0)!;

      if (matchText.startsWith('**') && matchText.endsWith('**')) {
        // Bold
        spans.add(
          TextSpan(
            text: matchText.substring(2, matchText.length - 2),
            style: baseStyle.copyWith(fontWeight: FontWeight.bold),
          ),
        );
      } else if (matchText.startsWith('*') && matchText.endsWith('*')) {
        // Italic
        spans.add(
          TextSpan(
            text: matchText.substring(1, matchText.length - 1),
            style: baseStyle.copyWith(fontStyle: FontStyle.italic),
          ),
        );
      } else if (matchText.startsWith('`') && matchText.endsWith('`')) {
        // Inline code
        spans.add(
          WidgetSpan(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                matchText.substring(1, matchText.length - 1),
                style: baseStyle.copyWith(
                  fontFamily: 'monospace',
                  fontSize: baseStyle.fontSize != null ? baseStyle.fontSize! * 0.9 : 12,
                ),
              ),
            ),
          ),
        );
      }

      lastIndex = match.end;
    }

    if (lastIndex < rawText.length) {
      spans.add(TextSpan(text: rawText.substring(lastIndex)));
    }

    return TextSpan(style: baseStyle, children: spans);
  }
}
