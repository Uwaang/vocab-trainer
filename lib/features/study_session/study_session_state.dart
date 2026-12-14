import 'dart:async';
import 'dart:collection';

import 'package:flutter_app/common/data/entity/exception/custom_exception.dart';
import 'package:flutter_app/common/data/entity/learning/learning_settings_entity.dart';
import 'package:flutter_app/common/data/enum/question_kind.dart';
import 'package:flutter_app/common/data/enum/review_rating.dart';
import 'package:flutter_app/common/provider/card_states_provider.dart';
import 'package:flutter_app/common/provider/gamification_provider.dart';
import 'package:flutter_app/common/provider/learning_settings_provider.dart';
import 'package:flutter_app/common/provider/today_summary_provider.dart';
import 'package:flutter_app/common/usecase/learning/build_session_use_case.dart';
import 'package:flutter_app/common/usecase/learning/learning_deps.dart';
import 'package:flutter_app/common/usecase/learning/study_snapshot.dart';
import 'package:flutter_app/common/usecase/learning/submit_answer_use_case.dart';
import 'package:flutter_app/core/flogger.dart';
import 'package:flutter_app/core/learning/answer_grader.dart';
import 'package:flutter_app/core/learning/example_picker.dart';
import 'package:flutter_app/core/learning/rewards.dart';
import 'package:flutter_app/core/learning/study_day.dart';
import 'package:flutter_app/core/learning/study_plan.dart';
import 'package:flutter_app/core/riverpod/state_handler.dart';
import 'package:flutter_app/core/tts/tts_service.dart';
import 'package:flutter_app/features/study_session/study_session_event.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'study_session_state.freezed.dart';
part 'study_session_state.g.dart';

/// How an answer is shown on the feedback screen.
enum AnswerVerdict {
  /// Right on the first try without help.
  correct,

  /// Right after a hint or a near-miss retry.
  helped,

  /// Wrong; the answer is shown and the sense comes back at the end of the session.
  wrong,
}

@freezed
sealed class StudyPhase with _$StudyPhase {
  /// A sense the learner has never studied: meaning and examples before the first question.
  const factory StudyPhase.intro({required QueueItem item}) = StudyPhaseIntro;

  const factory StudyPhase.question({
    required QueueItem item,

    /// Hints used so far; any hint lowers the rating.
    @Default(0) int hints,

    /// Leading letters of the answer that hints have given away (shown in the blank).
    @Default(0) int revealed,

    /// The latest hint, shown under the field until the next hint or near miss.
    HintStep? lastHint,
    @Default(false) bool nearMissShown,
    @Default(false) bool isSaving,
  }) = StudyPhaseQuestion;

  const factory StudyPhase.feedback({
    required QueueItem item,
    required AnswerVerdict verdict,
    required String input,
    required bool needsRetype,
    @Default(false) bool retypeDone,

    /// Study days until this sense is due again; null when the answer did not reschedule it (a retry).
    int? reviewInDays,

    /// First-try correct answers in a row this session, including this one.
    @Default(0) int combo,
  }) = StudyPhaseFeedback;

  const factory StudyPhase.summary({required SessionSummary summary}) = StudyPhaseSummary;
}

@freezed
abstract class SessionSummary with _$SessionSummary {
  const factory SessionSummary({
    @Default(0) int answered,
    @Default(0) int correctFirst,
    @Default(0) int helped,
    @Default(0) int wrong,
    @Default(0) int xp,
    @Default(false) bool hasMore,
  }) = _SessionSummary;
}

@freezed
abstract class StudySessionState with _$StudySessionState {
  const factory StudySessionState({
    required StudyPhase phase,
    required LearningSettingsEntity settings,
    required int position,
    required int total,
    @Default(SessionSummary()) SessionSummary stats,
    @Default(false) bool ttsAvailable,

    /// First-try correct answers in a row; reset by any other verdict.
    @Default(0) int combo,
  }) = _StudySessionState;
}

@riverpod
class StudySessionNotifier extends _$StudySessionNotifier with AutoDisposeStateHandler<StudySessionState> {
  late LearningDeps _deps;
  final _queue = ListQueue<QueueItem>();
  final _retries = <QueueItem>[];
  final _stopwatch = Stopwatch();
  TtsService? _tts;

  @override
  FutureOr<StudySessionState> build() async {
    _deps = LearningDeps.of(ref);
    final settingsFuture = ref.read(learningSettingsProvider.future);
    final ttsFuture = ref.read(ttsServiceProvider.future);
    final items = await buildStudyQueue(_deps);
    final settings = await settingsFuture;
    _tts = await ttsFuture;
    _queue
      ..clear()
      ..addAll(items);
    _retries.clear();
    final initial = StudySessionState(
      phase: const StudyPhase.summary(summary: SessionSummary()),
      settings: settings,
      position: 0,
      total: items.length,
      ttsAvailable: _tts?.isAvailable ?? false,
    );
    return _queue.isEmpty ? initial : _advance(initial);
  }

  /// Leaves the intro card for the question.
  void startQuestion() {
    final current = currentData;
    final phase = current?.phase;
    if (current == null || phase is! StudyPhaseIntro) return;
    _stopwatch
      ..reset()
      ..start();
    setStateData(current.copyWith(phase: StudyPhase.question(item: phase.item)));
  }

  /// Gives a hint based on what is typed in the field, at most [AnswerGrader.maxHints].
  void useHint(String input) {
    final current = currentData;
    final phase = current?.phase;
    if (current == null || phase is! StudyPhaseQuestion || phase.isSaving) return;
    if (phase.hints >= AnswerGrader.maxHints) return;
    final item = phase.item;
    final step = AnswerGrader.nextHint(
      input: input,
      answer: item.answer,
      revealed: phase.revealed,
      forms: [item.word.lemma, ...item.word.forms],
      previous: phase.lastHint,
    );
    setStateData(
      current.copyWith(
        phase: phase.copyWith(
          hints: phase.hints + (step.charged ? 1 : 0),
          revealed: step.revealed,
          lastHint: step,
        ),
      ),
    );
  }

  Future<void> submit(String input) async {
    final current = currentData;
    final phase = current?.phase;
    if (current == null || phase is! StudyPhaseQuestion || phase.isSaving || input.trim().isEmpty) return;
    final item = phase.item;
    final outcome = AnswerGrader.grade(input: input, answer: item.answer);

    if (outcome == GradeOutcome.nearMiss && !phase.nearMissShown) {
      // A near miss already counts as help, so the slips are marked right away at no hint cost.
      final marks = AnswerGrader.locate(input: input, answer: item.answer, revealed: phase.revealed);
      setStateData(current.copyWith(phase: phase.copyWith(nearMissShown: true, lastHint: marks)));
      ref.read(studySessionEventNotifierProvider.notifier).send(const StudySessionEvent.nearMiss());
      return;
    }

    final correct = outcome == GradeOutcome.correct;
    final helped = phase.hints > 0 || phase.nearMissShown;
    final verdict = !correct
        ? AnswerVerdict.wrong
        : helped
        ? AnswerVerdict.helped
        : AnswerVerdict.correct;
    // A second near miss is still close enough not to reset the card.
    final rating = switch (verdict) {
      AnswerVerdict.correct => ReviewRating.good,
      AnswerVerdict.helped => ReviewRating.hard,
      AnswerVerdict.wrong => outcome == GradeOutcome.nearMiss ? ReviewRating.hard : ReviewRating.again,
    };

    final events = ref.read(studySessionEventNotifierProvider.notifier);
    setStateData(current.copyWith(phase: phase.copyWith(isSaving: true)));
    final AnswerResult result;
    try {
      result = await submitAnswer(
        _deps,
        AnswerInput(
          item: item,
          correct: correct,
          rating: rating,
          hintsUsed: phase.hints,
          nearMiss: phase.nearMissShown || outcome == GradeOutcome.nearMiss,
          responseMs: _stopwatch.elapsedMilliseconds,
        ),
      );
    } on Exception catch (error) {
      Flogger.e('[StudySession] Saving the answer failed: $error');
      if (!ref.mounted) return;
      setStateData(currentData?.copyWith(phase: phase.copyWith(isSaving: false)));
      events.send(StudySessionEvent.saveFailed(CustomException.fromErrorObject(error: error)));
      return;
    }
    _stopwatch.stop();
    // The learner may have left the session while the answer was being saved.
    if (!ref.mounted) return;

    final stats = current.stats;
    final latest = currentData ?? current;
    final combo = verdict == AnswerVerdict.correct ? latest.combo + 1 : 0;
    final due = item.isRetry ? null : result.card?.due;
    setStateData(
      latest.copyWith(
        combo: combo,
        stats: stats.copyWith(
          answered: stats.answered + 1,
          correctFirst: stats.correctFirst + (verdict == AnswerVerdict.correct ? 1 : 0),
          helped: stats.helped + (verdict == AnswerVerdict.helped ? 1 : 0),
          wrong: stats.wrong + (verdict == AnswerVerdict.wrong ? 1 : 0),
          xp: stats.xp + result.log.xp + (result.goalAchieved ? RewardRules.goalBonusXp : 0),
        ),
        phase: StudyPhase.feedback(
          item: item,
          verdict: verdict,
          input: input.trim(),
          needsRetype: verdict == AnswerVerdict.wrong && latest.settings.retypeOnWrong,
          reviewInDays: due == null ? null : StudyDay.daysBetween(StudyDay.of(_deps.clock()), StudyDay.of(due)),
          combo: combo,
        ),
      ),
    );

    if (verdict == AnswerVerdict.wrong && !item.isRetry) {
      _retries.add(_retryOf(item, result));
    }
    if (result.goalAchieved) events.send(const StudySessionEvent.goalAchieved());
    for (final badge in result.newBadges) {
      events.send(StudySessionEvent.badgeEarned(badge));
    }
    final promoted = result.promotedTo;
    if (promoted != null) events.send(StudySessionEvent.leaguePromoted(promoted));
    if (latest.settings.autoPlayTts) await speak(item.example?.en ?? item.word.lemma);
  }

  /// Checks the copied answer after a wrong answer; returns whether it matched.
  bool confirmRetype(String input) {
    final current = currentData;
    final phase = current?.phase;
    if (current == null || phase is! StudyPhaseFeedback || !phase.needsRetype) return false;
    if (AnswerGrader.normalize(input) != AnswerGrader.normalize(phase.item.answer)) return false;
    setStateData(current.copyWith(phase: phase.copyWith(retypeDone: true)));
    return true;
  }

  Future<void> next() async {
    var current = currentData;
    final phase = current?.phase;
    if (current == null || phase is! StudyPhaseFeedback) return;
    if (phase.needsRetype && !phase.retypeDone) return;
    unawaited(_tts?.stop());
    if (_queue.isEmpty && _retries.isNotEmpty) {
      current = current.copyWith(total: current.total + _retries.length);
      _queue.addAll(_retries);
      _retries.clear();
    }
    if (_queue.isNotEmpty) {
      setStateData(_advance(current));
      return;
    }
    await _finish(current);
  }

  /// Starts another batch with what is left of today's plan.
  Future<void> continueSession() async {
    final current = currentData;
    if (current == null || current.phase is! StudyPhaseSummary) return;
    setStateLoading();
    try {
      final items = await buildStudyQueue(_deps);
      if (!ref.mounted) return;
      _queue
        ..clear()
        ..addAll(items);
      final restarted = current.copyWith(position: 0, total: items.length, stats: const SessionSummary());
      setStateData(_queue.isEmpty ? restarted.copyWith(phase: const StudyPhase.summary(summary: SessionSummary())) : _advance(restarted));
    } on Exception catch (error) {
      Flogger.e('[StudySession] Building the next batch failed: $error');
      if (!ref.mounted) return;
      setStateData(current);
      ref
          .read(studySessionEventNotifierProvider.notifier)
          .send(StudySessionEvent.saveFailed(CustomException.fromErrorObject(error: error)));
    }
  }

  /// Reads [text] aloud: the word or a sentence, depending on which speaker button was pressed.
  Future<void> speak(String text) async {
    final current = currentData;
    final tts = _tts;
    if (current == null || tts == null || !tts.isAvailable) return;
    try {
      await tts.stop();
      await tts.speak(text, rate: current.settings.speechRate);
    } on Exception catch (error) {
      Flogger.e('[StudySession] Speech failed: $error');
    }
  }

  StudySessionState _advance(StudySessionState current) {
    final item = _queue.removeFirst();
    final position = current.position + 1;
    if (item.isNew && item.kind == QuestionKind.example) {
      return current.copyWith(
        phase: StudyPhase.intro(item: item),
        position: position,
      );
    }
    _stopwatch
      ..reset()
      ..start();
    return current.copyWith(
      phase: StudyPhase.question(item: item),
      position: position,
    );
  }

  Future<void> _finish(StudySessionState current) async {
    var hasMore = false;
    try {
      final snapshot = await loadStudySnapshot(_deps);
      hasMore = !snapshot.availability.isEmpty;
    } on Exception catch (error) {
      Flogger.e('[StudySession] Checking what is left failed: $error');
    }
    if (!ref.mounted) return;
    setStateData(
      current.copyWith(
        phase: StudyPhase.summary(summary: current.stats.copyWith(hasMore: hasMore)),
      ),
    );
    ref
      ..invalidate(todaySummaryProvider)
      ..invalidate(gamificationSummaryProvider)
      ..invalidate(cardStatesProvider);
  }

  QueueItem _retryOf(QueueItem item, AnswerResult result) {
    final sense = item.sense;
    if (sense.examples.isEmpty) {
      return QueueItem(word: item.word, sense: sense, kind: QuestionKind.meaning, card: result.card, isRetry: true);
    }
    final example = pickExample(
      sense,
      seenAt: result.card?.exampleSeenAt ?? const {},
      lastExampleId: item.example?.id,
      exclude: {?item.example?.id},
    );
    return item.asRetry(example);
  }
}
