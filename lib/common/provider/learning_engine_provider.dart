import 'dart:math';

import 'package:flutter_app/core/learning/srs_scheduler.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:uuid/uuid.dart';

part 'learning_engine_provider.g.dart';

/// Current time; overridden in tests.
@Riverpod(keepAlive: true)
DateTime Function() clock(Ref ref) => DateTime.now;

@Riverpod(keepAlive: true)
Random random(Ref ref) => Random();

@Riverpod(keepAlive: true)
SrsScheduler srsScheduler(Ref ref) => SrsScheduler();

/// Creates ids for profiles and review logs.
@Riverpod(keepAlive: true)
String Function() idGenerator(Ref ref) => const Uuid().v4;
