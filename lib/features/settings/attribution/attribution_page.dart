import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_app/common/extension/async_value.dart';
import 'package:flutter_app/common/extension/build_context.dart';
import 'package:flutter_app/common/usecase/wordbook/load_wordbook_use_case.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

@RoutePage()
class AttributionPage extends ConsumerWidget {
  const AttributionPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = context.locale;
    final theme = Theme.of(context);
    final state = ref.watch(wordbookProvider);
    return Scaffold(
      appBar: AppBar(title: Text(locale.attributionTitle)),
      body: state.mapContentState(
        provider: wordbookProvider,
        data: (index) {
          final wordbook = index.wordbook;
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(locale.attributionWordbook, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Text(wordbook.title, style: theme.textTheme.titleLarge),
                  const SizedBox(height: 4),
                  SelectableText(wordbook.source, style: theme.textTheme.bodyMedium),
                  const SizedBox(height: 12),
                  SelectableText(wordbook.attribution, style: theme.textTheme.bodyMedium),
                  const SizedBox(height: 8),
                  Text(locale.attributionLicense(wordbook.license), style: theme.textTheme.bodyMedium),
                  const SizedBox(height: 24),
                  OutlinedButton.icon(
                    onPressed: () => showLicensePage(context: context, applicationName: locale.appName),
                    icon: const Icon(Icons.description_outlined),
                    label: Text(locale.attributionLicenses),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
