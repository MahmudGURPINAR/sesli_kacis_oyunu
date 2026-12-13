import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Görme engelli modu için Türkçe metin okuma (TTS) ve
/// assets/sounds/ altındaki .mp3 ses efektlerini yöneten servis.
class AudioService {
  final FlutterTts _flutterTts = FlutterTts();
  final AudioPlayer _effectPlayer = AudioPlayer();
  int _speakToken = 0;

  /// TTS ayarları: Türkçe, hız 0.5, ses 1.0, ton 1.0
  Future<void> init() async {
    try {
      await _flutterTts.setLanguage('tr-TR');
      await _flutterTts.setSpeechRate(0.5);
      await _flutterTts.setVolume(1.0);
      await _flutterTts.setPitch(1.0);
      await _flutterTts.awaitSpeakCompletion(false);
      await _effectPlayer.setReleaseMode(ReleaseMode.stop);
    } catch (e) {
      debugPrint('AudioService.init hatası: $e');
    }
  }

  Future<void> _safeStopTts() async {
    try {
      await _flutterTts.stop().timeout(const Duration(milliseconds: 500));
    } catch (e) {
      debugPrint('AudioService TTS stop hatası: $e');
    }
  }

  /// Devam eden konuşmayı keser, sonra yeni metni seslendirir.
  /// Sıra sayacı ve kısa bekleme ile hızlı tıklamalarda TTS kilitlenmesini önler.
  Future<void> speak(String text) async {
    if (text.trim().isEmpty) return;

    final int token = ++_speakToken;
    await _safeStopTts();
    await Future.delayed(const Duration(milliseconds: 80));

    if (token != _speakToken) return;

    try {
      await _flutterTts.speak(text);
    } catch (e) {
      debugPrint('AudioService.speak hatası: $e');
    }
  }

  /// Konuşmayı anında durdurur.
  Future<void> stopSpeaking() async {
    _speakToken++;
    await _safeStopTts();
  }

  /// Ses efektini çalar. Örnek: playEffect('tap.mp3')
  /// AssetSource yolu 'assets/' ile başlamaz; audioplayers bunu kendisi ekler.
  Future<void> playEffect(String fileName) async {
    try {
      await _effectPlayer.stop();
      await _effectPlayer.play(AssetSource('sounds/$fileName'));
    } catch (e) {
      debugPrint('AudioService.playEffect hatası: $e');
    }
  }

  /// Ekran kapanırken kaynakları serbest bırakmak için (isteğe bağlı).
  Future<void> dispose() async {
    _speakToken++;
    await _safeStopTts();
    try {
      await _effectPlayer.dispose();
    } catch (e) {
      debugPrint('AudioService.dispose hatası: $e');
    }
  }
}
