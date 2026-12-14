import 'package:flutter/material.dart';
import 'package:flutter_app/common/data/entity/learning/learning_settings_entity.dart';
import 'package:flutter_app/common/data/enum/speech_rate.dart';
import 'package:flutter_app/common/extension/build_context.dart';
import 'package:flutter_app/features/settings/settings_state.dart';

class SettingsPageContent extends StatelessWidget {
  const SettingsPageContent({
    required this.state,
    required this.showDebugTools,
    required this.onChanged,
    required this.onThemeChanged,
    required this.onExport,
    required this.onImport,
    required this.onReset,
    required this.onAttribution,
    required this.onDebugTools,
    super.key,
  });

  final SettingsState state;
  final bool showDebugTools;
  final ValueChanged<LearningSettingsEntity> onChanged;
  final ValueChanged<ThemeMode> onThemeChanged;
  final VoidCallback onExport;
  final VoidCallback onImport;
  final VoidCallback onReset;
  final VoidCallback onAttribution;
  final VoidCallback onDebugTools;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final locale = context.locale;
    final settings = state.settings;
    const step = 10;
    const divisions = (LearningSettingsEntity.maxDailyNewQuota - LearningSettingsEntity.minDailyNewQuota) ~/ step;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            _SectionTitle(locale.settingsStudySection),
            ListTile(
              title: Text(locale.settingsDailyNew),
              trailing: Text(locale.settingsDailyNewValue(settings.dailyNewQuota), style: theme.textTheme.titleMedium),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Slider(
                key: const Key('settings_daily_new'),
                value: settings.dailyNewQuota
                    .clamp(LearningSettingsEntity.minDailyNewQuota, LearningSettingsEntity.maxDailyNewQuota)
                    .toDouble(),
                min: LearningSettingsEntity.minDailyNewQuota.toDouble(),
                max: LearningSettingsEntity.maxDailyNewQuota.toDouble(),
                divisions: divisions,
                label: locale.settingsDailyNewValue(settings.dailyNewQuota),
                onChanged: (value) => onChanged(settings.copyWith(dailyNewQuota: value.round())),
              ),
            ),
            ListTile(
              title: Text(locale.settingsStartBand),
              trailing: DropdownButton<int>(
                key: const Key('settings_start_band'),
                value: state.bands.contains(settings.startBand) ? settings.startBand : null,
                items: [
                  for (final band in state.bands) DropdownMenuItem(value: band, child: Text(locale.wordbookBand(band))),
                ],
                onChanged: (band) {
                  if (band == null) return;
                  onChanged(
                    settings.copyWith(startBandByWordbook: {...settings.startBandByWordbook, settings.activeWordbookId: band}),
                  );
                },
              ),
            ),
            SwitchListTile(
              title: Text(locale.settingsShowBlankLength),
              value: settings.showBlankLength,
              onChanged: (value) => onChanged(settings.copyWith(showBlankLength: value)),
            ),
            SwitchListTile(
              title: Text(locale.settingsRetypeOnWrong),
              value: settings.retypeOnWrong,
              onChanged: (value) => onChanged(settings.copyWith(retypeOnWrong: value)),
            ),
            if (state.ttsAvailable) ...[
              SwitchListTile(
                title: Text(locale.settingsAutoPlay),
                value: settings.autoPlayTts,
                onChanged: (value) => onChanged(settings.copyWith(autoPlayTts: value)),
              ),
              ListTile(
                title: Text(locale.settingsSpeechRate),
                trailing: SegmentedButton<SpeechRate>(
                  segments: [
                    ButtonSegment(value: SpeechRate.slow, label: Text(locale.settingsSpeechSlow)),
                    ButtonSegment(value: SpeechRate.normal, label: Text(locale.settingsSpeechNormal)),
                  ],
                  selected: {settings.speechRate},
                  onSelectionChanged: (selected) => onChanged(settings.copyWith(speechRate: selected.first)),
                ),
              ),
            ],
            // Three segments do not fit beside the title on a phone: place them below it.
            ListTile(
              title: Text(locale.settingsTheme),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: SegmentedButton<ThemeMode>(
                  segments: [
                    ButtonSegment(value: ThemeMode.system, label: Text(locale.settingsThemeSystem)),
                    ButtonSegment(value: ThemeMode.light, label: Text(locale.settingsThemeLight)),
                    ButtonSegment(value: ThemeMode.dark, label: Text(locale.settingsThemeDark)),
                  ],
                  selected: {state.themeMode},
                  onSelectionChanged: (selected) => onThemeChanged(selected.first),
                ),
              ),
            ),
            const Divider(),
            _SectionTitle(locale.settingsDataSection),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Text(locale.settingsBackupHint, style: theme.textTheme.bodySmall),
            ),
            ListTile(
              key: const Key('settings_export'),
              leading: const Icon(Icons.upload_file_outlined),
              title: Text(locale.settingsExport),
              onTap: onExport,
            ),
            ListTile(
              key: const Key('settings_import'),
              leading: const Icon(Icons.download_outlined),
              title: Text(locale.settingsImport),
              onTap: onImport,
            ),
            ListTile(
              key: const Key('settings_reset'),
              leading: Icon(Icons.delete_outline, color: theme.colorScheme.error),
              title: Text(locale.settingsReset, style: TextStyle(color: theme.colorScheme.error)),
              onTap: onReset,
            ),
            const Divider(),
            _SectionTitle(locale.settingsAboutSection),
            ListTile(
              key: const Key('settings_attribution'),
              leading: const Icon(Icons.info_outline),
              title: Text(locale.settingsAttribution),
              onTap: onAttribution,
            ),
            if (showDebugTools)
              ListTile(
                leading: const Icon(Icons.bug_report_outlined),
                title: Text(locale.settingsDebugTools),
                onTap: onDebugTools,
              ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(text, style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.primary)),
    );
  }
}
