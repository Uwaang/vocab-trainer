import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_app/app/navigation/app_router.dart';
import 'package:flutter_app/app/theme/app_theme.dart';
import 'package:flutter_app/app/theme/custom_color_scheme.dart';
import 'package:flutter_app/common/component/custom_button/custom_button_primary.dart';
import 'package:flutter_app/common/data/entity/wordbook/example_entity.dart';
import 'package:flutter_app/common/data/entity/wordbook/sense_entity.dart';
import 'package:flutter_app/common/extension/build_context.dart';
import 'package:flutter_app/core/learning/answer_grader.dart';
import 'package:flutter_app/core/learning/study_plan.dart';
import 'package:flutter_app/features/study_session/study_session_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class StudySessionPageContent extends ConsumerWidget {
  const StudySessionPageContent({
    required this.state,
    required this.onDone,
    super.key,
  });

  final StudySessionState state;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(studySessionProvider.notifier);
    final child = switch (state.phase) {
      StudyPhaseIntro(:final item) => _IntroView(
        key: ValueKey(('intro', state.position)),
        item: item,
        ttsAvailable: state.ttsAvailable,
        onSpeak: notifier.speak,
        onStart: notifier.startQuestion,
      ),
      final StudyPhaseQuestion phase => _QuestionView(
        key: ValueKey(('question', state.position)),
        phase: phase,
        showBlankLength: state.settings.showBlankLength,
        onSubmit: notifier.submit,
        onHint: notifier.useHint,
      ),
      final StudyPhaseFeedback phase => _FeedbackView(
        key: ValueKey(('feedback', state.position)),
        phase: phase,
        ttsAvailable: state.ttsAvailable,
        onSpeak: notifier.speak,
        onRetype: notifier.confirmRetype,
        onNext: notifier.next,
      ),
      StudyPhaseSummary(:final summary) => _SummaryView(
        summary: summary,
        onContinue: notifier.continueSession,
        onDone: onDone,
      ),
    };
    return Center(
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 640), child: child),
    );
  }
}

/// A scrollable body with a fixed action area at the bottom.
///
/// Text fields belong in [actions]: the bottom area stays above the keyboard, so focusing a field
/// never scrolls the sentence and its translation out of view.
class _PhaseLayout extends StatelessWidget {
  const _PhaseLayout({required this.content, required this.actions, this.header});

  final List<Widget> content;
  final List<Widget> actions;

  /// Pinned above the scrolling content, so focusing a field below cannot scroll it away.
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Column(
      children: [
        if (header != null) Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 0), child: header),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            children: content,
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(16, 8, 16, keyboardOpen ? 8 : 20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: actions),
        ),
      ],
    );
  }
}

class _SenseHeader extends StatelessWidget {
  const _SenseHeader({required this.item, this.ttsAvailable = false, this.onSpeak});

  final QueueItem item;
  final bool ttsAvailable;

  /// Reads the word itself aloud.
  final ValueChanged<String>? onSpeak;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final speak = onSpeak;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 12, 16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: item.word.lemma, style: theme.textTheme.headlineSmall),
                        TextSpan(
                          text: '  ${item.word.pos}',
                          style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(item.sense.ko, style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.primary)),
                  const SizedBox(height: 2),
                  Text(
                    item.sense.gloss,
                    style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            if (ttsAvailable && speak != null)
              IconButton.filledTonal(
                key: const Key('study_speak_word'),
                icon: const Icon(Icons.record_voice_over_rounded),
                tooltip: context.locale.studyListenWord,
                onPressed: () => speak(item.word.lemma),
              ),
          ],
        ),
      ),
    );
  }
}

/// A small rounded label used on and above the quiz card.
class _Tag extends StatelessWidget {
  const _Tag({required this.label, required this.background, required this.foreground, this.icon, super.key});

  final String label;
  final Color background;
  final Color foreground;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[Icon(icon, size: 14, color: foreground), const SizedBox(width: 4)],
            Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(color: foreground, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

/// One card holding the Korean translation (tinted top half) and the English sentence (bottom half).
class _QuizCard extends StatelessWidget {
  const _QuizCard({required this.example, required this.english, this.tags = const [], this.memo, this.onSpeak});

  final ExampleEntity example;
  final Widget english;
  final List<Widget> tags;
  final String? memo;

  /// Reads the sentence aloud; only offered once the answer is shown.
  final ValueChanged<String>? onSpeak;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ColoredBox(
            color: theme.colorScheme.surfaceContainerLow,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (tags.isNotEmpty) ...[
                    Wrap(spacing: 6, runSpacing: 6, children: tags),
                    const SizedBox(height: 10),
                  ],
                  KoreanTranslation(example: example, style: theme.textTheme.titleMedium?.copyWith(height: 1.5)),
                  if (memo != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      '＊ $memo',
                      style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20, 20, onSpeak == null ? 20 : 8, 24),
            child: _withSentenceSpeaker(context, english, example.en, onSpeak),
          ),
        ],
      ),
    );
  }
}

/// Puts a sentence speaker button next to [sentence], so it is clear the sentence is read, not the word.
Widget _withSentenceSpeaker(BuildContext context, Widget sentence, String text, ValueChanged<String>? onSpeak) {
  if (onSpeak == null) return sentence;
  return Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: sentence),
      IconButton(
        key: const Key('study_speak_sentence'),
        icon: const Icon(Icons.volume_up_rounded),
        color: Theme.of(context).colorScheme.primary,
        tooltip: context.locale.studyListen,
        onPressed: () => onSpeak(text),
      ),
    ],
  );
}

/// The answer verdict shown above the revealed card.
class _VerdictBanner extends StatelessWidget {
  const _VerdictBanner({required this.icon, required this.label, required this.background, required this.foreground});

  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(AppTheme.controlRadius)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Icon(icon, color: foreground),
              const SizedBox(width: 10),
              Text(
                label,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(color: foreground, fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IntroView extends StatelessWidget {
  const _IntroView({
    required this.item,
    required this.ttsAvailable,
    required this.onSpeak,
    required this.onStart,
    super.key,
  });

  final QueueItem item;
  final bool ttsAvailable;
  final ValueChanged<String> onSpeak;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final locale = context.locale;
    final previews = item.sense.examples.where((e) => e.id != item.example?.id).take(2);
    return _PhaseLayout(
      content: [
        Align(
          alignment: Alignment.centerLeft,
          child: _Tag(
            label: locale.studyIntroLabel,
            icon: Icons.auto_awesome_rounded,
            background: theme.colorScheme.tertiaryContainer,
            foreground: theme.colorScheme.onTertiaryContainer,
          ),
        ),
        const SizedBox(height: 12),
        _SenseHeader(item: item, ttsAvailable: ttsAvailable, onSpeak: onSpeak),
        const SizedBox(height: 16),
        for (final example in previews)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Card(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 16, ttsAvailable ? 4 : 16, 16),
                child: _withSentenceSpeaker(
                  context,
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ExampleSentence(example: example, revealed: true, style: theme.textTheme.bodyLarge),
                      const SizedBox(height: 4),
                      KoreanTranslation(example: example, style: theme.textTheme.bodyMedium),
                    ],
                  ),
                  example.en,
                  ttsAvailable ? onSpeak : null,
                ),
              ),
            ),
          ),
      ],
      actions: [
        CustomButtonPrimary(key: const Key('study_intro_start'), text: locale.studyIntroStart, onPressed: onStart),
      ],
    );
  }
}

class _QuestionView extends StatefulWidget {
  const _QuestionView({
    required this.phase,
    required this.showBlankLength,
    required this.onSubmit,
    required this.onHint,
    super.key,
  });

  final StudyPhaseQuestion phase;
  final bool showBlankLength;
  final Future<void> Function(String input) onSubmit;
  final ValueChanged<String> onHint;

  @override
  State<_QuestionView> createState() => _QuestionViewState();
}

class _QuestionViewState extends State<_QuestionView> {
  final _controller = _MarkedTextController();
  final _focusNode = FocusNode();
  final _hintButtonFocus = FocusNode(canRequestFocus: false, skipTraversal: true);

  @override
  void didUpdateWidget(covariant _QuestionView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final step = widget.phase.lastHint;
    if (step == null || identical(step, oldWidget.phase.lastHint)) return;
    _focusNode.requestFocus();
    final TextEditingValue value;
    if (step.fillsField) {
      final hint = AnswerGrader.hint(widget.phase.item.answer, step.revealed);
      _controller.clearMarks();
      value = TextEditingValue(
        text: hint,
        selection: TextSelection.collapsed(offset: hint.length),
      );
    } else {
      _controller.mark(step.errors);
      final text = _controller.text;
      final cursor = step.errors.isEmpty ? text.length : step.errors.first.cursor.clamp(0, text.length);
      value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: cursor),
      );
    }
    _controller.value = value;
    // Regaining focus selects the whole field on some platforms; typing on would erase the input.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _controller.text == value.text) _controller.value = value;
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    _hintButtonFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    await widget.onSubmit(_controller.text);
    if (mounted) _focusNode.requestFocus();
  }

  void _hint() => widget.onHint(_controller.text);

  String? _helper(BuildContext context) {
    final locale = context.locale;
    final step = widget.phase.lastHint;
    if (step == null) return widget.phase.nearMissShown ? locale.studyNearMiss : null;
    final first = step.errors.isEmpty ? null : step.errors.first;
    final position = (first?.start ?? 0) + 1;
    final message = switch (step.kind) {
      HintKind.firstLetter => locale.studyHintFirstLetter,
      HintKind.nextLetter => locale.studyHintNextLetter,
      HintKind.keptPrefix => locale.studyHintKeptPrefix(step.kept),
      HintKind.wrongStart => locale.studyHintWrongStart,
      HintKind.lastLetter => locale.studyHintLastLetter,
      HintKind.wordForm => locale.studyHintWordForm,
      HintKind.formEnding => locale.studyHintEnding(step.ending),
      HintKind.alreadyCorrect => locale.studyHintAlreadyCorrect,
      HintKind.located when step.errors.length > 1 => locale.studyHintSeveral(step.errors.length),
      HintKind.located => switch (first?.kind) {
        SpellingErrorKind.missing => locale.studyHintMissingLetter(position),
        SpellingErrorKind.extra => locale.studyHintExtraLetter(position),
        SpellingErrorKind.swapped => locale.studyHintSwapped,
        _ => locale.studyHintWrongLetter(position),
      },
      HintKind.letterTold => switch (first?.kind) {
        SpellingErrorKind.missing => locale.studyHintTellMissing(first!.letters, position),
        SpellingErrorKind.extra => locale.studyHintTellExtra(position),
        SpellingErrorKind.swapped => locale.studyHintTellSwapped(first!.letters),
        _ => locale.studyHintTellWrong(first?.letters ?? '', position),
      },
    };
    final free = step.kind == HintKind.located && !step.charged;
    return free ? locale.studyNearMissAt(message) : message;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final locale = context.locale;
    final phase = widget.phase;
    final item = phase.item;
    final example = item.example;
    final hintsLeft = AnswerGrader.maxHints - phase.hints;

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyH, control: true): _hint,
        const SingleActivator(LogicalKeyboardKey.keyH, meta: true): _hint,
      },
      child: _PhaseLayout(
        content: [
          if (example != null)
            _QuizCard(
              example: example,
              tags: [
                if (item.isRetry)
                  _Tag(
                    label: locale.studyRetryLabel,
                    icon: Icons.replay_rounded,
                    background: theme.colorScheme.errorContainer,
                    foreground: theme.colorScheme.onErrorContainer,
                  ),
              ],
              english: ExampleSentence(
                example: example,
                revealed: false,
                hint: AnswerGrader.hint(item.answer, phase.revealed),
                showLength: widget.showBlankLength,
                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w400, height: 1.6),
              ),
            )
          else
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (item.isRetry) ...[
                      _Tag(
                        label: locale.studyRetryLabel,
                        icon: Icons.replay_rounded,
                        background: theme.colorScheme.errorContainer,
                        foreground: theme.colorScheme.onErrorContainer,
                      ),
                      const SizedBox(height: 10),
                    ],
                    Text(
                      locale.studyMeaningPrompt,
                      style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 12),
                    Text(item.sense.ko, style: theme.textTheme.headlineSmall),
                    const SizedBox(height: 4),
                    Text(item.sense.gloss, style: theme.textTheme.bodyLarge),
                    if (widget.showBlankLength) ...[
                      const SizedBox(height: 8),
                      Text(locale.studyBlankWithLength(item.answer.length), style: theme.textTheme.bodyMedium),
                    ],
                  ],
                ),
              ),
            ),
        ],
        actions: [
          TextField(
            key: const Key('study_answer_field'),
            controller: _controller,
            focusNode: _focusNode,
            autofocus: true,
            autocorrect: false,
            enableSuggestions: false,
            keyboardType: TextInputType.visiblePassword,
            textInputAction: TextInputAction.done,
            enabled: !phase.isSaving,
            style: theme.textTheme.titleLarge,
            decoration: InputDecoration(
              hintText: locale.studyAnswerHint,
              helperText: _helper(context),
              helperMaxLines: 2,
              helperStyle: TextStyle(color: theme.colorScheme.onTertiaryContainer, fontWeight: FontWeight.w700),
            ),
            // Keep the keyboard up after "done"; the field is refocused for a near miss or a hint.
            onEditingComplete: () {},
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 8),
          // Taps on these buttons are not "outside" the answer field, so a mouse click keeps it focused.
          TextFieldTapRegion(
            child: Row(
              children: [
                OutlinedButton.icon(
                  key: const Key('study_hint'),
                  // Keeps the keyboard and the cursor in the answer field.
                  focusNode: _hintButtonFocus,
                  onPressed: hintsLeft > 0 && !phase.isSaving ? _hint : null,
                  icon: Icon(Icons.lightbulb_rounded, color: hintsLeft > 0 ? theme.colorScheme.tertiary : null),
                  label: Text(locale.studyHintsLeft(hintsLeft)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: CustomButtonPrimary(
                    key: const Key('study_submit'),
                    text: locale.studySubmit,
                    isLoading: phase.isSaving,
                    onPressed: _submit,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FeedbackView extends StatefulWidget {
  const _FeedbackView({
    required this.phase,
    required this.ttsAvailable,
    required this.onSpeak,
    required this.onRetype,
    required this.onNext,
    super.key,
  });

  final StudyPhaseFeedback phase;
  final bool ttsAvailable;
  final ValueChanged<String> onSpeak;
  final bool Function(String input) onRetype;
  final VoidCallback onNext;

  @override
  State<_FeedbackView> createState() => _FeedbackViewState();
}

class _FeedbackViewState extends State<_FeedbackView> {
  final _retypeController = TextEditingController();
  final _focusNode = FocusNode();
  bool _retypeError = false;

  @override
  void dispose() {
    _retypeController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _confirmRetype() {
    final ok = widget.onRetype(_retypeController.text);
    setState(() => _retypeError = !ok);
    if (!ok) _focusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final locale = context.locale;
    final phase = widget.phase;
    final item = phase.item;
    final example = item.example;
    final waitingForRetype = phase.needsRetype && !phase.retypeDone;
    final success = Theme.of(context).extension<AppSemanticColors>()!.success;
    final (icon, label, background, foreground) = switch (phase.verdict) {
      AnswerVerdict.correct => (Icons.check_circle_rounded, locale.studyCorrect, success.withValues(alpha: 0.12), success),
      AnswerVerdict.helped => (
        Icons.check_circle_outline_rounded,
        locale.studyCorrectWithHelp,
        theme.colorScheme.tertiaryContainer,
        theme.colorScheme.onTertiaryContainer,
      ),
      AnswerVerdict.wrong => (
        Icons.cancel_rounded,
        locale.studyWrong,
        theme.colorScheme.errorContainer,
        theme.colorScheme.onErrorContainer,
      ),
    };
    final otherSenses = item.word.senses.where((s) => s.id != item.sense.id).toList();
    final days = phase.reviewInDays;
    final tags = [
      if (days != null)
        _Tag(
          key: const Key('study_review_in'),
          label: _reviewLabel(context, days),
          icon: Icons.event_repeat_rounded,
          background: theme.colorScheme.primaryContainer,
          foreground: theme.colorScheme.onPrimaryContainer,
        ),
      if (phase.combo >= 2)
        _Tag(
          label: locale.studyCombo(phase.combo),
          icon: Icons.local_fire_department_rounded,
          background: theme.colorScheme.tertiaryContainer,
          foreground: theme.colorScheme.onTertiaryContainer,
        ),
    ];

    return _PhaseLayout(
      header: _VerdictBanner(icon: icon, label: label, background: background, foreground: foreground),
      content: [
        if (phase.verdict == AnswerVerdict.wrong) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(locale.studyAnswerWas(item.answer), style: theme.textTheme.titleMedium),
                Text(
                  locale.studyYourAnswer(phase.input),
                  style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (example == null && tags.isNotEmpty) ...[
          Wrap(spacing: 6, runSpacing: 6, children: tags),
          const SizedBox(height: 12),
        ],
        if (example != null) ...[
          _QuizCard(
            example: example,
            tags: tags,
            memo: item.sense.ko,
            onSpeak: widget.ttsAvailable ? widget.onSpeak : null,
            english: ExampleSentence(
              example: example,
              revealed: true,
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w400, height: 1.6),
            ),
          ),
          const SizedBox(height: 12),
        ],
        _SenseHeader(item: item, ttsAvailable: widget.ttsAvailable, onSpeak: widget.onSpeak),
        if (otherSenses.isNotEmpty) ...[
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              locale.studyOtherSenses,
              style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
          for (final sense in otherSenses) _OtherSense(sense: sense),
        ],
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => context.router.push(WordDetailRoute(lemma: item.word.lemma)),
            icon: const Icon(Icons.open_in_new),
            label: Text(locale.studyWordDetail),
          ),
        ),
      ],
      actions: [
        if (waitingForRetype) ...[
          TextField(
            key: const Key('study_retype_field'),
            controller: _retypeController,
            focusNode: _focusNode,
            autofocus: true,
            autocorrect: false,
            enableSuggestions: false,
            keyboardType: TextInputType.visiblePassword,
            decoration: InputDecoration(
              labelText: locale.studyRetypePrompt,
              errorText: _retypeError ? locale.studyAnswerWas(item.answer) : null,
            ),
            onEditingComplete: () {},
            onSubmitted: (_) => _confirmRetype(),
          ),
          const SizedBox(height: 8),
        ],
        if (waitingForRetype)
          CustomButtonPrimary(key: const Key('study_retype_submit'), text: locale.studySubmit, onPressed: _confirmRetype)
        else
          Focus(
            autofocus: true,
            onKeyEvent: (_, event) {
              if (event is KeyDownEvent &&
                  (event.logicalKey == LogicalKeyboardKey.enter || event.logicalKey == LogicalKeyboardKey.numpadEnter)) {
                widget.onNext();
                return KeyEventResult.handled;
              }
              return KeyEventResult.ignored;
            },
            child: CustomButtonPrimary(key: const Key('study_next'), text: locale.studyNext, onPressed: widget.onNext),
          ),
      ],
    );
  }
}

/// "N일 뒤 복습", switching to months and years for long FSRS intervals.
String _reviewLabel(BuildContext context, int days) {
  final locale = context.locale;
  if (days <= 0) return locale.studyReviewToday;
  if (days < 30) return locale.studyReviewInDays(days);
  if (days < 365) return locale.studyReviewInMonths((days / 30).round());
  return locale.studyReviewInYears((days / 365).round());
}

class _OtherSense extends StatelessWidget {
  const _OtherSense({required this.sense});

  final SenseEntity sense;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      dense: true,
      title: Text(sense.ko),
      subtitle: Text(sense.gloss),
    );
  }
}

class _SummaryView extends StatelessWidget {
  const _SummaryView({required this.summary, required this.onContinue, required this.onDone});

  final SessionSummary summary;
  final VoidCallback onContinue;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final locale = context.locale;
    final empty = summary.answered == 0;
    return _PhaseLayout(
      content: [
        const SizedBox(height: 24),
        Center(
          child: CircleAvatar(
            radius: 44,
            backgroundColor: empty ? theme.colorScheme.primaryContainer : theme.colorScheme.tertiaryContainer,
            child: Icon(
              empty ? Icons.check_rounded : Icons.celebration_rounded,
              size: 44,
              color: empty ? theme.colorScheme.onPrimaryContainer : theme.colorScheme.onTertiaryContainer,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          empty ? locale.studySummaryEmpty : locale.studySummaryTitle,
          style: theme.textTheme.headlineSmall,
          textAlign: TextAlign.center,
        ),
        if (!empty) ...[
          const SizedBox(height: 8),
          Text(
            locale.studySummaryXp(summary.xp),
            style: theme.textTheme.headlineSmall?.copyWith(color: theme.colorScheme.tertiary, fontWeight: FontWeight.w800),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          Card(
            child: Column(
              children: [
                ListTile(title: Text(locale.studySummaryAnswered), trailing: Text('${summary.answered}')),
                ListTile(title: Text(locale.studySummaryCorrect), trailing: Text('${summary.correctFirst}')),
                ListTile(title: Text(locale.studySummaryHelped), trailing: Text('${summary.helped}')),
                ListTile(title: Text(locale.studySummaryWrong), trailing: Text('${summary.wrong}')),
              ],
            ),
          ),
        ],
      ],
      actions: [
        if (summary.hasMore) ...[
          OutlinedButton(key: const Key('study_continue'), onPressed: onContinue, child: Text(locale.studySummaryContinue)),
          const SizedBox(height: 8),
        ],
        CustomButtonPrimary(key: const Key('study_done'), text: locale.studySummaryDone, onPressed: onDone),
      ],
    );
  }
}

/// The English sentence with the target word blanked out, or emphasised once revealed.
class ExampleSentence extends StatelessWidget {
  const ExampleSentence({
    required this.example,
    required this.revealed,
    this.hint = '',
    this.showLength = false,
    this.style,
    super.key,
  });

  final ExampleEntity example;
  final bool revealed;
  final String hint;
  final bool showLength;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final locale = context.locale;
    final base = style ?? theme.textTheme.bodyLarge;
    final start = example.answerStart;
    final end = start + example.answer.length;
    final before = example.en.substring(0, start);
    final after = example.en.substring(end);

    final InlineSpan target;
    if (revealed) {
      target = WidgetSpan(
        alignment: PlaceholderAlignment.baseline,
        baseline: TextBaseline.alphabetic,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: theme.colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            example.answer,
            style: base?.copyWith(color: theme.colorScheme.onPrimaryContainer, fontWeight: FontWeight.w700),
          ),
        ),
      );
    } else {
      final length = example.answer.length;
      final shown = showLength ? hint.padRight(length, '_') : (hint.isEmpty ? '' : '$hint…');
      target = WidgetSpan(
        alignment: PlaceholderAlignment.baseline,
        baseline: TextBaseline.alphabetic,
        child: Semantics(
          label: showLength ? locale.studyBlankWithLength(length) : locale.studyBlank,
          value: hint,
          child: ExcludeSemantics(
            child: Container(
              constraints: const BoxConstraints(minWidth: 72),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.4), width: 1.5),
              ),
              child: Text(
                shown,
                style: base?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.bold,
                  letterSpacing: showLength ? 2 : null,
                ),
              ),
            ),
          ),
        ),
      );
    }
    return Text.rich(
      TextSpan(
        style: base,
        children: [
          TextSpan(text: before),
          target,
          TextSpan(text: after),
        ],
      ),
    );
  }
}

/// The Korean translation with the part matching the target word highlighted by background and weight.
class KoreanTranslation extends StatelessWidget {
  const KoreanTranslation({required this.example, this.style, super.key});

  final ExampleEntity example;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final base = style ?? theme.textTheme.bodyMedium;
    final ko = example.ko;
    final start = example.koHlStart.clamp(0, ko.length);
    final end = (start + example.koHlLen).clamp(start, ko.length);
    return Text.rich(
      TextSpan(
        style: base,
        children: [
          TextSpan(text: ko.substring(0, start)),
          TextSpan(
            text: ko.substring(start, end),
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: theme.extension<AppSemanticColors>()?.success ?? theme.colorScheme.primary,
            ),
          ),
          TextSpan(text: ko.substring(end)),
        ],
      ),
    );
  }
}

/// The answer field's controller: marks spelling slips until the learner edits the text.
class _MarkedTextController extends TextEditingController {
  List<SpellingError> _marks = const [];
  String? _markedText;

  void mark(List<SpellingError> marks) {
    _marks = marks;
    _markedText = text;
    notifyListeners();
  }

  void clearMarks() {
    _marks = const [];
    _markedText = null;
  }

  @override
  TextSpan buildTextSpan({required BuildContext context, required bool withComposing, TextStyle? style}) {
    if (_marks.isEmpty || text != _markedText) return super.buildTextSpan(context: context, withComposing: withComposing, style: style);
    final scheme = Theme.of(context).colorScheme;
    final slip = TextStyle(
      color: scheme.error,
      backgroundColor: scheme.errorContainer,
      decoration: TextDecoration.underline,
      decorationColor: scheme.error,
      decorationStyle: TextDecorationStyle.wavy,
    );
    // A missing letter opens a gap after the letter before it, underlined; the cursor waits after it.
    final gap = TextStyle(
      letterSpacing: 14,
      decoration: TextDecoration.underline,
      decorationColor: scheme.error,
      decorationStyle: TextDecorationStyle.dashed,
      decorationThickness: 2,
    );
    final children = <InlineSpan>[];
    var at = 0;
    for (final mark in [..._marks]..sort((a, b) => a.start.compareTo(b.start))) {
      final start = mark.start.clamp(at, text.length);
      final end = mark.end.clamp(start, text.length);
      if (mark.kind == SpellingErrorKind.missing) {
        if (start > at) {
          children
            ..add(TextSpan(text: text.substring(at, start - 1)))
            ..add(TextSpan(text: text.substring(start - 1, start), style: gap));
          at = start;
        }
        continue;
      }
      if (start > at) children.add(TextSpan(text: text.substring(at, start)));
      children.add(TextSpan(text: text.substring(start, end), style: slip));
      at = end;
    }
    if (at < text.length) children.add(TextSpan(text: text.substring(at)));
    return TextSpan(style: style, children: children);
  }
}
