import 'package:flutter_app/common/data/entity/exception/custom_exception.dart';
import 'package:flutter_app/common/usecase/learning/complete_onboarding_use_case.dart';
import 'package:flutter_app/common/usecase/wordbook/load_wordbook_use_case.dart';
import 'package:flutter_app/core/flogger.dart';
import 'package:flutter_app/core/riverpod/state_handler.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'onboarding_state.freezed.dart';
part 'onboarding_state.g.dart';

@freezed
abstract class OnboardingBand with _$OnboardingBand {
  const factory OnboardingBand({
    required int band,
    required int wordCount,
    required List<String> sampleWords,
  }) = _OnboardingBand;
}

@freezed
abstract class OnboardingState with _$OnboardingState {
  const factory OnboardingState({
    required String wordbookTitle,
    required List<OnboardingBand> bands,
    required int selectedBand,
    @Default(false) bool isSaving,
  }) = _OnboardingState;
}

@riverpod
class OnboardingStateNotifier extends _$OnboardingStateNotifier with AutoDisposeStateHandler {
  @override
  FutureOr<OnboardingState> build() async {
    final index = await ref.watch(wordbookProvider.future);
    final bands = [
      for (final band in index.bands)
        OnboardingBand(
          band: band,
          wordCount: index.words.where((w) => w.band == band).length,
          sampleWords: index.words.where((w) => w.band == band).take(3).map((w) => w.lemma).toList(),
        ),
    ];
    return OnboardingState(wordbookTitle: index.wordbook.title, bands: bands, selectedBand: bands.first.band);
  }

  void select(int band) => setStateData(currentData?.copyWith(selectedBand: band));

  /// Saves the start band; returns false when saving failed.
  Future<bool> complete() async {
    final current = currentData;
    if (current == null || current.isSaving) return false;
    setStateData(current.copyWith(isSaving: true));
    try {
      await ref.read(completeOnboardingUseCaseProvider(startBand: current.selectedBand).future);
      return true;
    } on Exception catch (error) {
      Flogger.e('[Onboarding] Saving failed: ${CustomException.fromErrorObject(error: error)}');
      setStateData(currentData?.copyWith(isSaving: false));
      return false;
    }
  }
}
