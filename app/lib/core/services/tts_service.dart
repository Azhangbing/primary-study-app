import 'package:flutter_tts/flutter_tts.dart';

import 'app_prefs_service.dart';

class TtsService {
  TtsService._();
  static final TtsService instance = TtsService._();

  final FlutterTts _tts = FlutterTts();

  Future<void> speak(
    String text, {
    required String subject,
    bool? slowOverride,
  }) async {
    final cleaned = text
        .replaceAll(RegExp(r'_{2,}'), ', ')
        .replaceAll('_', ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (cleaned.isEmpty) return;
    await AppPrefsService.instance.ensureLoaded();
    final slow = slowOverride ?? AppPrefsService.instance.slowEnglish;
    try {
      await _tts.stop();
      if (subject == 'english') {
        await _tts.setLanguage('en-US');
        await _tts.setSpeechRate(slow ? 0.35 : 0.46);
      } else {
        await _tts.setLanguage('zh-CN');
        await _tts.setSpeechRate(slow ? 0.42 : 0.50);
      }
      await _tts.speak(cleaned);
    } catch (_) {
      // 某些精简 ROM 可能未装 TTS 语音包，静默忽略避免崩溃。
    }
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }
}
