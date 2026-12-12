import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_app/app/navigation/app_router.dart';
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
class _PhaseLayout extends StatelessWidget {
  const _PhaseLayout({required this.content, required this.actions});

  final List<Widget> content;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
            children: content,
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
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
  final VoidCallback? onSpeak;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${item.word.lemma}  ·  ${item.word.pos}', style: theme.textTheme.headlineSmall),
              const SizedBox(height: 4),
              Text(item.sense.ko, style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.primary)),
              Text(item.sense.gloss, style: theme.textTheme.bodyMedium),
            ],
          ),
        ),
        if (ttsAvailable && onSpeak != null)
          IconButton(
            icon: const Icon(Icons.volume_up_outlined),
            tooltip: context.locale.studyListen,
            onPressed: onSpeak,
          ),
      ],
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
  final VoidCallback onSpeak;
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
          child: Chip(label: Text(locale.studyIntroLabel), avatar: const Icon(Icons.fiber_new_outlined)),
        ),
        const SizedBox(height: 12),
        _SenseHeader(item: item, ttsAvailable: ttsAvailable, onSpeak: onSpeak),
        const SizedBox(height: 16),
        for (final example in previews)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Card.outlined(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ExampleSentence(example: example, revealed: true, style: theme.textTheme.bodyLarge),
                    const SizedBox(height: 4),
                    KoreanTranslation(example: example, style: theme.textTheme.bodyMedium),
                  ],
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
  final VoidCallback onHint;

  @override
  State<_QuestionView> createState() => _QuestionViewState();
}

class _QuestionViewState extends State<_QuestionView> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();

  @override
  void didUpdateWidget(covariant _QuestionView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final hint = AnswerGrader.hint(widget.phase.item.answer, widget.phase.hints);
    if (widget.phase.hints > oldWidget.phase.hints && !_controller.text.startsWith(hint)) {
      _controller.value = TextEditingValue(
        text: hint,
        selection: TextSelection.collapsed(offset: hint.length),
      );
    }
    if (widget.phase.nearMissShown && !oldWidget.phase.nearMissShown) {
      _controller.selection = TextSelection(baseOffset: 0, extentOffset: _controller.text.length);
      _focusNode.requestFocus();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    await widget.onSubmit(_controller.text);
    if (mounted) _focusNode.requestFocus();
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
        const SingleActivator(LogicalKeyboardKey.keyH, control: true): widget.onHint,
        const SingleActivator(LogicalKeyboardKey.keyH, meta: true): widget.onHint,
      },
      child: _PhaseLayout(
        content: [
          if (item.isRetry)
            Align(
              alignment: Alignment.centerLeft,
              child: Chip(label: Text(locale.studyRetryLabel), avatar: const Icon(Icons.replay)),
            ),
          if (example != null) ...[
            ExampleSentence(
              example: example,
              revealed: false,
              hint: AnswerGrader.hint(item.answer, phase.hints),
              showLength: widget.showBlankLength,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            KoreanTranslation(example: example, style: theme.textTheme.titleMedium),
          ] else ...[
            Text(locale.studyMeaningPrompt, style: theme.textTheme.labelLarge),
            const SizedBox(height: 12),
            Text(item.sense.ko, style: theme.textTheme.headlineSmall),
            const SizedBox(height: 4),
            Text(item.sense.gloss, style: theme.textTheme.bodyLarge),
            if (widget.showBlankLength) ...[
              const SizedBox(height: 8),
              Text(locale.studyBlankWithLength(item.answer.length), style: theme.textTheme.bodyMedium),
            ],
          ],
          const SizedBox(height: 24),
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
            decoration: InputDecoration(
              labelText: locale.studyAnswerHint,
              border: const OutlineInputBorder(),
              helperText: phase.nearMissShown ? locale.studyNearMiss : null,
            ),
            onSubmitted: (_) => _submit(),
          ),
        ],
        actions: [
          Row(
            children: [
              OutlinedButton.icon(
                key: const Key('study_hint'),
                onPressed: hintsLeft > 0 && !phase.isSaving ? widget.onHint : null,
                icon: const Icon(Icons.lightbulb_outline),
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
  final VoidCallback onSpeak;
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
    final (icon, label, color) = switch (phase.verdict) {
      AnswerVerdict.correct => (Icons.check_circle, locale.studyCorrect, theme.colorScheme.primary),
      AnswerVerdict.helped => (Icons.check_circle_outline, locale.studyCorrectWithHelp, theme.colorScheme.tertiary),
      AnswerVerdict.wrong => (Icons.cancel, locale.studyWrong, theme.colorScheme.error),
    };
    final otherSenses = item.word.senses.where((s) => s.id != item.sense.id).toList();

    return _PhaseLayout(
      content: [
        Semantics(
          liveRegion: true,
          child: Row(
            children: [
              Icon(icon, color: color),
              const SizedBox(width: 8),
              Text(
                label,
                style: theme.textTheme.titleLarge?.copyWith(color: color, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
        if (phase.verdict == AnswerVerdict.wrong) ...[
          const SizedBox(height: 8),
          Text(locale.studyAnswerWas(item.answer), style: theme.textTheme.titleMedium),
          Text(locale.studyYourAnswer(phase.input), style: theme.textTheme.bodyMedium),
        ],
        const SizedBox(height: 16),
        if (example != null) ...[
          ExampleSentence(example: example, revealed: true, style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          KoreanTranslation(example: example, style: theme.textTheme.titleMedium),
          const SizedBox(height: 20),
        ],
        _SenseHeader(item: item, ttsAvailable: widget.ttsAvailable, onSpeak: widget.onSpeak),
        if (otherSenses.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(locale.studyOtherSenses, style: theme.textTheme.labelLarge),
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
        if (phase.needsRetype) ...[
          const SizedBox(height: 8),
          TextField(
            key: const Key('study_retype_field'),
            controller: _retypeController,
            focusNode: _focusNode,
            autofocus: true,
            autocorrect: false,
            enableSuggestions: false,
            keyboardType: TextInputType.visiblePassword,
            enabled: waitingForRetype,
            decoration: InputDecoration(
              labelText: locale.studyRetypePrompt,
              border: const OutlineInputBorder(),
              errorText: _retypeError ? locale.studyAnswerWas(item.answer) : null,
            ),
            onSubmitted: (_) => _confirmRetype(),
          ),
        ],
      ],
      actions: [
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

class _OtherSense extends StatelessWidget {
  const _OtherSense({required this.sense});

  final SenseEntity sense;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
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
        Icon(empty ? Icons.check_circle_outline : Icons.celebration_outlined, size: 56, color: theme.colorScheme.primary),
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
            style: theme.textTheme.titleLarge?.copyWith(color: theme.colorScheme.primary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          Card.outlined(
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
      target = TextSpan(
        text: example.answer,
        style: base?.copyWith(fontWeight: FontWeight.bold, decoration: TextDecoration.underline),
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
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: theme.colorScheme.primary, width: 2)),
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
              fontWeight: FontWeight.bold,
              backgroundColor: theme.colorScheme.primaryContainer,
              color: theme.colorScheme.onPrimaryContainer,
            ),
          ),
          TextSpan(text: ko.substring(end)),
        ],
      ),
    );
  }
}
