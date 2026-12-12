import 'package:flutter_app/core/database/app_database_io.dart'
    if (dart.library.js_interop) 'package:flutter_app/core/database/app_database_web.dart'
    as platform;
import 'package:flutter_app/core/database/learning_store.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_database.g.dart';

/// The learning database: a file on native platforms, IndexedDB on the web.
@Riverpod(keepAlive: true)
Future<LearningStore> learningStore(Ref ref) async {
  final database = await platform.openLearningDatabase();
  ref.onDispose(database.close);
  return LearningStore(database);
}
