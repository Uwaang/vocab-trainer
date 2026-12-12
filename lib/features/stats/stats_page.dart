import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_app/common/extension/async_value.dart';
import 'package:flutter_app/common/extension/build_context.dart';
import 'package:flutter_app/features/stats/stats_page_content.dart';
import 'package:flutter_app/features/stats/stats_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

@RoutePage()
class StatsPage extends ConsumerWidget {
  const StatsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(statsStateProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.locale.statsTitle), centerTitle: false),
      body: state.mapContentState(
        provider: statsStateProvider,
        data: (data) => RefreshIndicator(
          onRefresh: () => ref.refresh(statsStateProvider.future),
          child: StatsPageContent(state: data),
        ),
      ),
    );
  }
}
