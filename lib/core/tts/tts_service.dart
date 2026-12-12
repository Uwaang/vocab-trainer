import 'package:flutter/foundation.dart';
import 'package:flutter_app/common/data/enum/speech_rate.dart';
import 'package:flutter_app/core/flogger.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'tts_service.g.dart';

/// Reads English sentences aloud with the device's speech engine.
abstract interface class TtsService {
  /// False when the platform or device has no English voice; hide the listen buttons then.
  bool get isAvailable;

  Future<void> speak(String text, {SpeechRate rate = SpeechRate.normal});

  Future<void> stop();
}

class NoopTtsService implements TtsService {
  const NoopTtsService();

  @override
  bool get isAvailable => false;

  @override
  Future<void> speak(String text, {SpeechRate rate = SpeechRate.normal}) async {}

  @override
  Future<void> stop() async {}
}

class FlutterTtsService implements TtsService {
  FlutterTtsService._(this._tts);

  final FlutterTts _tts;
  bool _available = false;

  /// Returns a ready service, or a [NoopTtsService] when no English voice exists.
  static Future<TtsService> create() async {
    try {
      final service = FlutterTtsService._(FlutterTts());
      final result = await service._tts.setLanguage('en-US');
      service._available = result == 1 || result == true || kIsWeb;
      if (!service._available) return const NoopTtsService();
      await service._tts.awaitSpeakCompletion(false);
      return service;
    } on Object catch (error, stackTrace) {
      Flogger.e('[TtsService] Unavailable: $error', stackTrace: stackTrace);
      return const NoopTtsService();
    }
  }

  @override
  bool get isAvailable => _available;

  @override
  Future<void> speak(String text, {SpeechRate rate = SpeechRate.normal}) async {
    try {
      await _tts.stop();
      await _tts.setSpeechRate(_rateValue(rate));
      await _tts.speak(text);
    } on Object catch (error) {
      // Browsers can refuse audio without a user gesture; listening is optional.
      Flogger.w('[TtsService] Speak failed: $error');
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _tts.stop();
    } on Object catch (error) {
      Flogger.w('[TtsService] Stop failed: $error');
    }
  }

  /// flutter_tts uses 0.5 as normal speed on Android and iOS, but 1.0 on the web and desktop.
  static double _rateValue(SpeechRate rate) {
    final mobile = !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);
    final normal = mobile ? 0.5 : 1.0;
    return rate == SpeechRate.slow ? normal * 0.7 : normal;
  }
}

@Riverpod(keepAlive: true)
Future<TtsService> ttsService(Ref ref) async {
  // flutter_tts has no Linux implementation.
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.linux) return const NoopTtsService();
  final service = await FlutterTtsService.create();
  ref.onDispose(service.stop);
  return service;
}
