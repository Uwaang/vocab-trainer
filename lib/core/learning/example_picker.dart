import 'package:flutter_app/common/data/entity/wordbook/example_entity.dart';
import 'package:flutter_app/common/data/entity/wordbook/sense_entity.dart';

/// Picks the example to show for [sense]: never shown first, then least recently shown,
/// never the same one as last time unless it is the only one.
ExampleEntity pickExample(
  SenseEntity sense, {
  required Map<String, DateTime> seenAt,
  String? lastExampleId,
  Set<String> exclude = const {},
}) {
  var candidates = sense.examples.where((e) => e.id != lastExampleId && !exclude.contains(e.id)).toList();
  if (candidates.isEmpty) candidates = sense.examples.where((e) => e.id != lastExampleId).toList();
  if (candidates.isEmpty) candidates = sense.examples;
  ExampleEntity? best;
  DateTime? bestSeen;
  for (final example in candidates) {
    final seen = seenAt[example.id];
    if (seen == null) return example;
    if (bestSeen == null || seen.isBefore(bestSeen)) {
      best = example;
      bestSeen = seen;
    }
  }
  return best!;
}
