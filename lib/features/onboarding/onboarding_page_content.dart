import 'package:flutter/material.dart';
import 'package:flutter_app/common/component/custom_button/custom_button_primary.dart';
import 'package:flutter_app/common/extension/build_context.dart';
import 'package:flutter_app/features/onboarding/onboarding_state.dart';

class OnboardingPageContent extends StatelessWidget {
  const OnboardingPageContent({
    required this.state,
    required this.onSelect,
    required this.onStart,
    super.key,
  });

  final OnboardingState state;
  final ValueChanged<int> onSelect;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final locale = context.locale;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 32, 20, 16),
                children: [
                  Icon(Icons.school_outlined, size: 48, color: theme.colorScheme.primary),
                  const SizedBox(height: 16),
                  Text(locale.onboardingTitle, style: theme.textTheme.headlineSmall),
                  const SizedBox(height: 8),
                  Text(locale.onboardingBody, style: theme.textTheme.bodyLarge),
                  const SizedBox(height: 8),
                  Text(state.wordbookTitle, style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary)),
                  const SizedBox(height: 32),
                  Text(locale.onboardingBandTitle, style: theme.textTheme.titleLarge),
                  const SizedBox(height: 8),
                  Text(locale.onboardingBandBody, style: theme.textTheme.bodyMedium),
                  const SizedBox(height: 16),
                  for (final band in state.bands)
                    Card.outlined(
                      key: Key('onboarding_band_${band.band}'),
                      child: ListTile(
                        selected: band.band == state.selectedBand,
                        leading: Icon(band.band == state.selectedBand ? Icons.radio_button_checked : Icons.radio_button_unchecked),
                        title: Text('${locale.onboardingBandLabel(band.band)} · ${locale.onboardingBandWords(band.wordCount)}'),
                        subtitle: Text(band.sampleWords.join(', ')),
                        onTap: () => onSelect(band.band),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: SizedBox(
                width: double.infinity,
                child: CustomButtonPrimary(
                  key: const Key('onboarding_start'),
                  text: locale.onboardingStart,
                  isLoading: state.isSaving,
                  onPressed: onStart,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
