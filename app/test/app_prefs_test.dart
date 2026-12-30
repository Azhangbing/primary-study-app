import 'package:flutter_test/flutter_test.dart';
import 'package:primary_study_app/core/services/app_prefs_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('AppPrefsService toggles large font scale and slow English speech rate', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = AppPrefsService.instance;
    await prefs.ensureLoaded();

    await prefs.setLargeFont(false);
    await prefs.setSlowEnglish(false);
    expect(prefs.readingScale, 1.0);
    expect(prefs.englishSpeechRate, 0.46);

    await prefs.setLargeFont(true);
    await prefs.setSlowEnglish(true);
    expect(prefs.readingScale, 1.15);
    expect(prefs.englishSpeechRate, 0.35);

    await prefs.setLargeFont(false);
    await prefs.setSlowEnglish(false);
  });
}
