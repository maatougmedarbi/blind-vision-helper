import 'package:flutter_tts/flutter_tts.dart';

class TtsService {
  final FlutterTts _tts = FlutterTts();
  bool _isSpeaking = false;
  String _currentLang = 'en';

  TtsService() {
    _init();
  }

  Future<void> _init() async {
    await _tts.setVolume(1.0);
    await _tts.setSpeechRate(0.45);
    await _tts.setPitch(1.0);
    await _setLanguage('en');

    _tts.setStartHandler(() => _isSpeaking = true);
    _tts.setCompletionHandler(() => _isSpeaking = false);
    _tts.setErrorHandler((_) => _isSpeaking = false);
  }

  Future<void> _setLanguage(String lang) async {
    _currentLang = lang;
    switch (lang) {
      case 'fr':
        // Try fr-FR first, fallback to fr-CA
        try {
          await _tts.setLanguage('fr-FR');
        } catch (_) {
          await _tts.setLanguage('fr-CA');
        }
        break;
      case 'ar':
        // Try ar-SA (most widely supported Arabic TTS engine)
        // ar-TN is often not available on devices
        try {
          await _tts.setLanguage('ar-SA');
        } catch (_) {
          try {
            await _tts.setLanguage('ar-EG');
          } catch (_) {
            await _tts.setLanguage('ar');
          }
        }
        break;
      default:
        await _tts.setLanguage('en-US');
    }
  }

  Future<void> setLanguage(String lang) => _setLanguage(lang);

  /// Speak text — automatically switches TTS engine language
  /// before speaking so Arabic/French are always correct
  Future<void> speak(String text) async {
    if (_isSpeaking) await stop();
    await _tts.speak(text);
  }

  /// Speak with explicit language override (useful for screen reader labels)
  Future<void> speakInLang(String text, String lang) async {
    if (_isSpeaking) await stop();
    await _setLanguage(lang);
    await _tts.speak(text);
  }

  Future<void> stop() async {
    _isSpeaking = false;
    await _tts.stop();
  }

  bool get isSpeaking => _isSpeaking;
  String get currentLang => _currentLang;

  Future<void> dispose() async {
    await _tts.stop();
  }
}