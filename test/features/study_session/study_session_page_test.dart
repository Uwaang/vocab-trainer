import 'package:flutter/material.dart';
import 'package:flutter_app/app/configuration/configuration.dart';
import 'package:flutter_app/app/setup/flavor.dart';
import 'package:flutter_app/app/theme/app_theme.dart';
import 'package:flutter_app/assets/app_localizations.gen.dart';
import 'package:flutter_app/features/study_session/study_session_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/learning_container.dart';
import '../../helpers/learning_fixtures.dart';

void main() {
  Configuration.setup(flavor: Flavor.develop);
  late ProviderContainer container;

  Future<void> pumpSession(WidgetTester tester) async {
    final harness = LearningTestHarness(
      wordbook: testWordbook(words: 2),
      store: await tester.runAsync(memoryLearningStore) ?? (throw StateError('no store')),
      now: DateTime(2026, 3, 2, 10),
    );
    container = harness.container();
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('ko'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.getThemeData(brightness: Brightness.light),
          home: const StudySessionPage(),
        ),
      ),
    );
    await _settle(tester);
  }

  testWidgets('a new sense is introduced, answered, and a wrong answer is copied and asked again', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpSession(tester);

    // First new sense: intro card, then the blank question.
    expect(find.text('새 단어'), findsOneWidget);
    await tester.tap(find.byKey(const Key('study_intro_start')));
    await _settle(tester);
    expect(find.bySemanticsLabel(RegExp('빈칸')), findsOneWidget);
    semantics.dispose();

    await tester.enterText(find.byKey(const Key('study_answer_field')), 'w1');
    await tester.tap(find.byKey(const Key('study_submit')));
    await _settle(tester);
    expect(find.text('정답!'), findsOneWidget);
    // A scheduled answer tells when the sense comes back.
    expect(find.byKey(const Key('study_review_in')), findsOneWidget);
    expect(find.textContaining(RegExp('(일|개월|년) 뒤 복습')), findsOneWidget);

    await tester.tap(find.byKey(const Key('study_next')));
    await _settle(tester);

    // Second new sense: answer wrong, copy the answer, then move on.
    await tester.tap(find.byKey(const Key('study_intro_start')));
    await _settle(tester);
    await tester.enterText(find.byKey(const Key('study_answer_field')), 'zz');
    await tester.tap(find.byKey(const Key('study_submit')));
    await _settle(tester);
    expect(find.text('오답'), findsOneWidget);
    expect(find.byKey(const Key('study_next')), findsNothing);

    // Both senses are now scheduled, which completes today's goal.
    expect(find.text('오늘 목표를 달성했어요! +20 XP'), findsOneWidget);
    await tester.tap(find.byKey(const Key('study_reward_close')));
    await _settle(tester);

    await tester.enterText(find.byKey(const Key('study_retype_field')), 'w2');
    await tester.tap(find.byKey(const Key('study_retype_submit')));
    await _settle(tester);
    await tester.tap(find.byKey(const Key('study_next')));
    await _settle(tester);

    // The wrong sense comes back once more at the end with another example.
    expect(find.text('다시 풀기'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('study_answer_field')), 'w2');
    await tester.tap(find.byKey(const Key('study_submit')));
    await _settle(tester);
    // A retry does not reschedule the card, so no interval is shown.
    expect(find.byKey(const Key('study_review_in')), findsNothing);
    await tester.tap(find.byKey(const Key('study_next')));
    await _settle(tester);

    expect(find.text('학습 완료'), findsOneWidget);
    expect(find.byKey(const Key('study_done')), findsOneWidget);
  });

  testWidgets('a hint builds on what was typed and counts as help', (tester) async {
    await pumpSession(tester);
    await tester.tap(find.byKey(const Key('study_intro_start')));
    await _settle(tester);

    // A wrong guess is replaced by the first letter, with a note on what was wrong.
    await tester.enterText(find.byKey(const Key('study_answer_field')), 'zz');
    await tester.tap(find.byKey(const Key('study_hint')));
    await _settle(tester);
    final field = tester.widget<TextField>(find.byKey(const Key('study_answer_field')));
    expect(field.controller!.text, 'w');
    // The cursor stays after the filled letter, so typing continues the word instead of replacing it.
    expect(field.controller!.selection, const TextSelection.collapsed(offset: 1));
    expect(field.focusNode!.hasFocus, isTrue);
    expect(find.text('첫 글자부터 달라요. 첫 글자를 채웠어요.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('study_answer_field')), 'w1');
    await tester.tap(find.byKey(const Key('study_submit')));
    await _settle(tester);
    expect(find.text('정답 (도움 받음)'), findsOneWidget);
  });
}

/// Lets the in-memory database finish its work between frames.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
    await tester.pump(const Duration(milliseconds: 100));
  }
}
