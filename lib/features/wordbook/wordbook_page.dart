import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_app/app/navigation/app_router.dart';
import 'package:flutter_app/common/extension/async_value.dart';
import 'package:flutter_app/common/extension/build_context.dart';
import 'package:flutter_app/features/wordbook/wordbook_page_content.dart';
import 'package:flutter_app/features/wordbook/wordbook_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

@RoutePage()
class WordbookPage extends ConsumerWidget {
  const WordbookPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(wordbookStateProvider);
    final notifier = ref.read(wordbookStateProvider.notifier);
    return Scaffold(
      appBar: AppBar(title: Text(context.locale.wordbookTitle), centerTitle: false),
      body: state.mapContentState(
        provider: wordbookStateProvider,
        data: (data) => WordbookPageContent(
          state: data,
          onQueryChanged: notifier.setQuery,
          onBandChanged: notifier.setBandFilter,
          onWordTap: (lemma) => context.router.push(WordDetailRoute(lemma: lemma)),
        ),
      ),
    );
  }
}
