import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 本地轻量阅读与朗读偏好（100% 存本机 SharedPreferences）
class AppPrefsService extends ChangeNotifier {
  AppPrefsService._();
  static final AppPrefsService instance = AppPrefsService._();

  static const _kLargeFontKey = 'pref_reading_large_font';
  static const _kSlowEnglishKey = 'pref_tts_slow_english';

  bool _loaded = false;
  bool _largeFont = false;
  bool _slowEnglish = false;

  bool get largeFont => _largeFont;
  bool get slowEnglish => _slowEnglish;

  /// 连续长卷精讲的字号缩放倍数：标准 1.0，护眼大字 1.15
  double get readingScale => _largeFont ? 1.15 : 1.0;

  /// 英语朗读语速：慢速 0.35（约 0.75x），标准 0.46（约 1.0x）
  double get englishSpeechRate => _slowEnglish ? 0.35 : 0.46;

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();
    _largeFont = prefs.getBool(_kLargeFontKey) ?? false;
    _slowEnglish = prefs.getBool(_kSlowEnglishKey) ?? false;
    _loaded = true;
    notifyListeners();
  }

  Future<void> setLargeFont(bool value) async {
    if (_largeFont == value && _loaded) return;
    _largeFont = value;
    _loaded = true;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kLargeFontKey, value);
  }

  Future<void> setSlowEnglish(bool value) async {
    if (_slowEnglish == value && _loaded) return;
    _slowEnglish = value;
    _loaded = true;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kSlowEnglishKey, value);
  }
}
