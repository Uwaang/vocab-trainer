import 'package:auto_route/auto_route.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_app/app/configuration/configuration.dart';
import 'package:flutter_app/app/navigation/app_router.dart';
import 'package:flutter_app/app/setup/flavor.dart';
import 'package:flutter_app/common/component/custom_snackbar/custom_snackbar_error.dart';
import 'package:flutter_app/common/component/custom_snackbar/custom_snackbar_success.dart';
import 'package:flutter_app/common/data/entity/learning/learning_settings_entity.dart';
import 'package:flutter_app/common/extension/async_value.dart';
import 'package:flutter_app/common/extension/build_context.dart';
import 'package:flutter_app/common/provider/card_states_provider.dart';
import 'package:flutter_app/common/provider/gamification_provider.dart';
import 'package:flutter_app/common/provider/theme_mode_provider.dart';
import 'package:flutter_app/common/provider/today_summary_provider.dart';
import 'package:flutter_app/common/usecase/learning/backup_use_case.dart';
import 'package:flutter_app/common/usecase/learning/update_learning_settings_use_case.dart';
import 'package:flutter_app/core/flogger.dart';
import 'package:flutter_app/core/learning/study_day.dart';
import 'package:flutter_app/features/settings/settings_page_content.dart';
import 'package:flutter_app/features/settings/settings_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

@RoutePage()
class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(settingsStateProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.locale.settingsTitle), centerTitle: false),
      body: state.mapContentState(
        provider: settingsStateProvider,
        data: (data) => SettingsPageContent(
          state: data,
          showDebugTools: Configuration.instance.flavor != Flavor.production,
          onChanged: (settings) => _save(context, ref, settings),
          onThemeChanged: (mode) => ref.read(themeModeProvider.notifier).setThemeMode(mode),
          onExport: () => _export(context, ref),
          onImport: () => _import(context, ref),
          onReset: () => _reset(context, ref),
          onAttribution: () => context.router.push(const AttributionRoute()),
          onDebugTools: () => context.router.push(const DebugToolsRoute()),
        ),
      ),
    );
  }

  Future<void> _save(BuildContext context, WidgetRef ref, LearningSettingsEntity settings) async {
    try {
      await ref.read(updateLearningSettingsUseCaseProvider(settings: settings).future);
      ref.invalidate(todaySummaryProvider);
    } on Exception catch (error) {
      Flogger.e('[Settings] Saving failed: $error');
      if (context.mounted) await CustomSnackbarError(context: context, message: context.locale.customExceptionGeneralMessage).show();
    }
  }

  void _refreshLearning(WidgetRef ref) {
    ref
      ..invalidate(todaySummaryProvider)
      ..invalidate(gamificationSummaryProvider)
      ..invalidate(cardStatesProvider);
  }

  Future<void> _export(BuildContext context, WidgetRef ref) async {
    final locale = context.locale;
    try {
      final bytes = await ref.read(exportBackupUseCaseProvider.future);
      final saved = await FilePicker.saveFile(
        dialogTitle: locale.settingsExport,
        fileName: 'vocab-trainer-backup-${StudyDay.of(DateTime.now())}.json',
        mimeType: 'application/json',
        bytes: bytes,
      );
      if (saved != null && context.mounted) await CustomSnackbarSuccess(context: context, message: locale.settingsExportDone).show();
    } on Exception catch (error) {
      Flogger.e('[Settings] Export failed: $error');
      if (context.mounted) await CustomSnackbarError(context: context, message: locale.customExceptionGeneralMessage).show();
    }
  }

  Future<void> _import(BuildContext context, WidgetRef ref) async {
    final locale = context.locale;
    final Uint8List bytes;
    try {
      final picked = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: const ['json']);
      if (picked == null) return;
      bytes = await picked.readAsBytes();
    } on Exception catch (error) {
      Flogger.e('[Settings] Reading the backup failed: $error');
      if (context.mounted) await CustomSnackbarError(context: context, message: locale.settingsImportFailed).show();
      return;
    }
    if (!context.mounted) return;
    final confirmed = await _confirm(
      context,
      title: locale.settingsImportTitle,
      body: locale.settingsImportBody,
      action: locale.settingsImportConfirm,
    );
    if (!confirmed || !context.mounted) return;
    try {
      await ref.read(importBackupUseCaseProvider(bytes: bytes).future);
      _refreshLearning(ref);
      if (context.mounted) await CustomSnackbarSuccess(context: context, message: locale.settingsImportDone).show();
    } on Exception catch (error) {
      Flogger.e('[Settings] Import failed: $error');
      if (context.mounted) await CustomSnackbarError(context: context, message: locale.settingsImportFailed).show();
    }
  }

  Future<void> _reset(BuildContext context, WidgetRef ref) async {
    final locale = context.locale;
    final first = await _confirm(
      context,
      title: locale.settingsResetTitle,
      body: locale.settingsResetBody,
      action: locale.settingsResetConfirm,
    );
    if (!first || !context.mounted) return;
    final second = await _confirm(
      context,
      title: locale.settingsResetConfirmAgainTitle,
      body: locale.settingsResetConfirmAgainBody,
      action: locale.settingsResetConfirm,
    );
    if (!second || !context.mounted) return;
    try {
      await ref.read(resetLearningUseCaseProvider.future);
      _refreshLearning(ref);
      if (context.mounted) await CustomSnackbarSuccess(context: context, message: locale.settingsResetDone).show();
    } on Exception catch (error) {
      Flogger.e('[Settings] Reset failed: $error');
      if (context.mounted) await CustomSnackbarError(context: context, message: locale.customExceptionGeneralMessage).show();
    }
  }

  Future<bool> _confirm(BuildContext context, {required String title, required String body, required String action}) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(context.locale.generalCancel)),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(action)),
        ],
      ),
    );
    return result ?? false;
  }
}
