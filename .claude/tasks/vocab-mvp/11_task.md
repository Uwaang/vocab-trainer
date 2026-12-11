<vision>
## What are we building?
`lib/core/tts/`에 TTS 서비스를 완성하고, 학습 세션 결과 화면과 단어 상세 화면에 TTS 버튼을 연결한다. `file_picker`로 백업 내보내기/가져오기 버튼을 설정 화면에 연결한다. Android 매니페스트에 TTS `<queries>` 추가.

## Why are we building it?
Task 7, 9, 10에서 TTS와 백업 버튼을 Noop/비활성화 상태로 두었다. 여기서 실제 구현으로 연결한다.

## How does it connect to everything else?
- `ttsServiceProvider` (Task 5 스켈레톤) → `FlutterTtsService` 완성
- 학습 세션 결과(Task 7) TTS 버튼 → `ttsService.speak(en)`
- 단어 상세(Task 9) TTS 버튼
- 설정 화면(Task 10) 백업 내보내기/가져오기 버튼 → `exportBackupUseCase`, `importBackupUseCase`

## What does success look like?
- TTS 버튼이 영어 문장을 읽어 준다 (Android/iOS에서 확인)
- Linux에서 TTS 버튼이 숨겨진다 (`isAvailable == false`)
- 백업 내보내기: JSON 파일 저장 다이얼로그 표시
- 백업 가져오기: 파일 선택 → 가져오기 성공 스낵바
- `fvm flutter analyze` 오류 없음
</vision>

<foundation>
## Data Model
새 클래스:
```dart
// lib/core/tts/flutter_tts_service.dart
class FlutterTtsService implements TtsService {
  final FlutterTts _tts;
  bool _available = false;

  static Future<FlutterTtsService> create() async {
    final svc = FlutterTtsService._();
    await svc._init();
    return svc;
  }

  Future<void> _init() async {
    if (Platform.isLinux) { _available = false; return; }
    await _tts.setLanguage('en-US');
    final voices = await _tts.getVoices;
    _available = (voices as List).any((v) => (v['locale'] as String).startsWith('en'));
  }

  @override bool get isAvailable => _available;
  @override Future<void> speak(String text) async {
    if (!_available) return;
    await _tts.stop();
    await _tts.speak(text);
  }
  @override Future<void> stop() => _tts.stop();

  Future<void> setRate(SpeechRate rate) async {
    await _tts.setSpeechRate(rate == SpeechRate.slow ? 0.5 : 0.75);
  }
}
```

## Dependencies
### Requires
- Task 7 완료 (학습 세션 TTS 버튼 훅 위치)
- Task 9 완료 (단어 상세 TTS 버튼)
- Task 10 완료 (설정 백업 버튼)

### Provides
- `lib/core/tts/flutter_tts_service.dart`
- 갱신된 `ttsServiceProvider` (Noop 대신 실 구현)
- 갱신된 Android `AndroidManifest.xml`
- 연결된 백업 내보내기/가져오기 흐름
</foundation>

<implementation>
## Core Behavior

### `ttsServiceProvider` 갱신 (Task 5에서 Noop였던 것)
```dart
@Riverpod(keepAlive: true)
Future<TtsService> ttsService(Ref ref) async {
  if (kIsWeb) return NoopTtsService();  // 웹 추후 검토
  if (Platform.isLinux) return NoopTtsService();
  return FlutterTtsService.create();
}
```
(웹은 `dart.library.html` check 필요 — `kIsWeb` 사용)

### Android `AndroidManifest.xml`
`<manifest>` 아래에 추가:
```xml
<queries>
  <intent>
    <action android:name="android.intent.action.TTS_SERVICE" />
  </intent>
</queries>
```
패키지: `flutter_tts` 문서 기준.

### TTS 버튼 연결
- `study_session_page_content.dart` 결과 단계: `ttsServiceProvider`가 `isAvailable`이면 IconButton(volume_up) 표시
- `word_detail_page_content.dart`: 의미별 첫 예문 en 텍스트 옆 TTS 버튼

### 백업 내보내기 (`settings_page_content.dart`)
```dart
Future<void> _export(BuildContext context, WidgetRef ref) async {
  final bytes = await ref.read(exportBackupUseCaseProvider.future);
  final fileName = 'vocab_backup_${DateTime.now().millisecondsSinceEpoch}.json';
  await FilePicker.platform.saveFile(
    dialogTitle: '백업 파일 저장',
    fileName: fileName,
    bytes: bytes,
    type: FileType.custom,
    allowedExtensions: ['json'],
  );
}
```

### 백업 가져오기
```dart
Future<void> _import(BuildContext context, WidgetRef ref) async {
  final result = await FilePicker.platform.pickFiles(
    type: FileType.custom,
    allowedExtensions: ['json'],
    withData: true,
  );
  if (result == null || result.files.isEmpty) return;
  final bytes = result.files.first.bytes;
  if (bytes == null) return;
  try {
    await ref.read(importBackupUseCaseProvider(bytes).future);
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(...);
  } catch (e) {
    // 오류 스낵바
  }
}
```

## Edge Cases
- 웹에서 `FilePicker.saveFile`: 실제 동작 확인 필요. 실패 시 `web` 패키지로 직접 다운로드 링크 생성.
- TTS `speak` 중 화면 나가기: `dispose`에서 `ttsService.stop()` 호출
- TTS 초기화 실패(음성 없음): `isAvailable = false`, 버튼 숨김
- 가져오기 도중 취소: 조용히 무시 (null 체크)
</implementation>

<constraints>
## Must Have
- Linux TTS 숨김 (`isAvailable == false`)
- 백업 가져오기 오류 시 스낵바 표시
- Android `<queries>` TTS 추가

## Must NOT Have
- TTS 직접 위젯에서 초기화 (ttsServiceProvider 통해서만)

## Follow Existing Patterns From
- `lib/core/tts/tts_service.dart` 인터페이스 (Task 5)
- `lib/common/` 스낵바 패턴
</constraints>

<quality_gates>
## No Gaping Problems
- [ ] `fvm flutter analyze` 오류 없음
- [ ] Android `AndroidManifest.xml` `<queries>` 추가 확인
- [ ] 백업 내보내기 버튼 연결 (파일 저장 대화상자 표시)
- [ ] 백업 가져오기 버튼 연결 (파일 선택 → 스낵바)

## Ready to Ship
- [ ] FlutterTtsService 완성
- [ ] TTS 버튼 세션·단어 상세에 연결
- [ ] 백업 내보내기/가져오기 완성
</quality_gates>

<context>
## Reference Materials
- `.claude/tasks/vocab-mvp/techspec.md` — "Integration Points: TTS, 백업 파일"
- `flutter_tts` pub.dev 문서
- `file_picker` pub.dev 문서

## Codebase Location
- `lib/core/tts/`
- `lib/features/study_session/study_session_page_content.dart`
- `lib/features/word_detail/word_detail_page_content.dart`
- `lib/features/settings/settings_page_content.dart`
- `android/app/src/main/AndroidManifest.xml`
</context>
