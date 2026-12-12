import 'package:flutter_app/common/data/entity/learning/card_state_entity.dart';
import 'package:flutter_app/core/database/app_database.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'card_states_provider.g.dart';

/// Every scheduled sense by id; invalidate after answers change it.
@riverpod
Future<Map<String, CardStateEntity>> cardStates(Ref ref) async {
  final store = await ref.watch(learningStoreProvider.future);
  return store.cards();
}
