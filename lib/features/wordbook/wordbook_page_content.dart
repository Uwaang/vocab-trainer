import 'package:flutter/material.dart';
import 'package:flutter_app/common/extension/build_context.dart';
import 'package:flutter_app/common/extension/learning_labels.dart';
import 'package:flutter_app/core/learning/word_status.dart';
import 'package:flutter_app/features/wordbook/wordbook_state.dart';

class WordbookPageContent extends StatelessWidget {
  const WordbookPageContent({
    required this.state,
    required this.onQueryChanged,
    required this.onBandChanged,
    required this.onWordTap,
    super.key,
  });

  final WordbookState state;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<int?> onBandChanged;
  final ValueChanged<String> onWordTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final locale = context.locale;
    final items = state.items;
    final progress = state.progress;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('wordbook_search'),
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search),
                        hintText: locale.wordbookSearchHint,
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                      autocorrect: false,
                      onChanged: onQueryChanged,
                    ),
                  ),
                  const SizedBox(width: 12),
                  DropdownButton<int?>(
                    key: const Key('wordbook_band'),
                    value: state.bandFilter,
                    onChanged: onBandChanged,
                    items: [
                      DropdownMenuItem(child: Text(locale.wordbookAllBands)),
                      for (final band in state.index.bands) DropdownMenuItem(value: band, child: Text(locale.wordbookBand(band))),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  locale.wordbookProgress(progress.mastered, progress.learning, progress.total),
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ),
            Expanded(
              child: items.isEmpty
                  ? Center(child: Text(locale.wordbookEmpty, style: theme.textTheme.bodyLarge))
                  : ListView.builder(
                      itemCount: items.length,
                      itemBuilder: (context, i) {
                        final item = items[i];
                        final word = item.word;
                        return ListTile(
                          key: Key('wordbook_word_${word.lemma}'),
                          title: Text('${word.lemma}  ·  ${word.pos}'),
                          subtitle: Text(word.senses.map((s) => s.ko).join(' / '), maxLines: 1, overflow: TextOverflow.ellipsis),
                          trailing: WordStatusChip(status: item.status),
                          onTap: () => onWordTap(word.lemma),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Learning status with a text label and an icon, never colour alone.
class WordStatusChip extends StatelessWidget {
  const WordStatusChip({required this.status, super.key});

  final WordLearningStatus status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (icon, background, foreground) = switch (status) {
      WordLearningStatus.notStarted => (Icons.circle_outlined, scheme.surfaceContainerHighest, scheme.onSurfaceVariant),
      WordLearningStatus.learning => (Icons.timelapse, scheme.secondaryContainer, scheme.onSecondaryContainer),
      WordLearningStatus.mastered => (Icons.verified, scheme.primaryContainer, scheme.onPrimaryContainer),
    };
    return Chip(
      avatar: Icon(icon, size: 16, color: foreground),
      label: Text(status.label(context.locale), style: TextStyle(color: foreground)),
      backgroundColor: background,
      side: BorderSide.none,
      visualDensity: VisualDensity.compact,
    );
  }
}
