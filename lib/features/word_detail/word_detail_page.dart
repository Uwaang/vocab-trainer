import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_app/common/extension/async_value.dart';
import 'package:flutter_app/common/extension/build_context.dart';
import 'package:flutter_app/core/tts/tts_service.dart';
import 'package:flutter_app/features/word_detail/word_detail_page_content.dart';
import 'package:flutter_app/features/word_detail/word_detail_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

@RoutePage()
class WordDetailPage extends ConsumerWidget {
  const WordDetailPage({@PathParam('lemma') required this.lemma, super.key});

  final String lemma;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = wordDetailStateProvider(lemma);
    final state = ref.watch(provider);
    return Scaffold(
      appBar: AppBar(title: Text(lemma)),
      body: state.mapContentState(
        provider: provider,
        data: (data) => data.word == null
            ? Center(child: Text(context.locale.wordDetailNotFound))
            : WordDetailPageContent(
                state: data,
                onSpeak: (text) async {
                  final tts = await ref.read(ttsServiceProvider.future);
                  await tts.speak(text, rate: data.settings.speechRate);
                },
              ),
      ),
    );
  }
}
