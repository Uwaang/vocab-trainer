import 'package:flutter/material.dart';
import 'package:flutter_app/common/extension/build_context.dart';
import 'package:flutter_app/features/study_session/study_session_page_content.dart';
import 'package:flutter_app/features/word_detail/word_detail_state.dart';
import 'package:intl/intl.dart';

class WordDetailPageContent extends StatelessWidget {
  const WordDetailPageContent({required this.state, required this.onSpeak, super.key});

  final WordDetailState state;
  final ValueChanged<String> onSpeak;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final locale = context.locale;
    final word = state.word!;
    final dateFormat = DateFormat.yMMMd(Localizations.localeOf(context).toLanguageTag());

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            Row(
              children: [
                Expanded(child: Text('${word.lemma}  ·  ${word.pos}', style: theme.textTheme.headlineSmall)),
                if (state.ttsAvailable)
                  IconButton(
                    icon: const Icon(Icons.volume_up_outlined),
                    tooltip: locale.studyListen,
                    onPressed: () => onSpeak(word.lemma),
                  ),
              ],
            ),
            Text(locale.wordDetailRankBand(word.rank, word.band), style: theme.textTheme.bodyMedium),
            if (word.forms.isNotEmpty) Text(locale.wordDetailForms(word.forms.join(', ')), style: theme.textTheme.bodyMedium),
            const SizedBox(height: 16),
            for (final (i, detail) in state.senses.indexed)
              Card.outlined(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(locale.wordDetailSense(i + 1), style: theme.textTheme.labelLarge),
                          const Spacer(),
                          if (detail.mastered)
                            Chip(
                              avatar: const Icon(Icons.verified, size: 16),
                              label: Text(locale.statusMastered),
                              visualDensity: VisualDensity.compact,
                            ),
                        ],
                      ),
                      Text(detail.sense.ko, style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.primary)),
                      Text(detail.sense.gloss, style: theme.textTheme.bodyMedium),
                      const SizedBox(height: 8),
                      if (detail.card case final card?) ...[
                        Text(locale.wordDetailNextReview(dateFormat.format(card.due.toLocal())), style: theme.textTheme.bodySmall),
                        Text(locale.wordDetailReviews(card.successfulReviews), style: theme.textTheme.bodySmall),
                        if (detail.retention case final retention?)
                          Text(locale.wordDetailRetention((retention * 100).round()), style: theme.textTheme.bodySmall),
                      ] else
                        Text(locale.wordDetailNotStarted, style: theme.textTheme.bodySmall),
                      if (detail.preview case final example?) ...[
                        const Divider(height: 24),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  ExampleSentence(example: example, revealed: true, style: theme.textTheme.bodyLarge),
                                  const SizedBox(height: 4),
                                  KoreanTranslation(example: example),
                                ],
                              ),
                            ),
                            if (state.ttsAvailable)
                              IconButton(
                                icon: const Icon(Icons.volume_up_outlined),
                                tooltip: locale.studyListen,
                                onPressed: () => onSpeak(example.en),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
