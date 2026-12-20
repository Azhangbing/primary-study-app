import 'package:flutter_tts/flutter_tts.dart';

class TtsService {
  TtsService._();
  static final TtsService instance = TtsService._();

  final FlutterTts _tts = FlutterTts();

  Future<void> speak(String text, {required String subject}) async {
    final cleaned = text.replaceAll('_', ' ').trim();
    if (cleaned.isEmpty) return;
    try {
      await _tts.stop();
      if (subject == 'english') {
        await _tts.setLanguage('en-US');
        await _tts.setSpeechRate(0.45);
      } else {
        await _tts.setLanguage('zh-CN');
        await _tts.setSpeechRate(0.5);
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
