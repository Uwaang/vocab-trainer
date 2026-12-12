import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_app/assets/assets.gen.dart';
import 'package:flutter_app/common/data/entity/wordbook/wordbook_entity.dart';
import 'package:flutter_app/core/learning/wordbook_index.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'load_wordbook_use_case.g.dart';

/// The active wordbook, parsed once and kept for the app's lifetime.
@Riverpod(keepAlive: true)
Future<WordbookIndex> wordbook(Ref ref) async {
  final source = await rootBundle.loadString(Assets.data.wordbooks.nawl);
  final wordbook = kIsWeb ? parseWordbook(source) : await compute(parseWordbook, source);
  return WordbookIndex(wordbook);
}

WordbookEntity parseWordbook(String source) => WordbookEntity.fromJson(jsonDecode(source) as Map<String, dynamic>);
