import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../data/v2_voice_lines.dart';

/// Görme engelli modu için seslendirme ve assets/sounds/ altındaki .mp3 ses
/// efektlerini yöneten servis.
///
/// Seslendirme iki katmanlıdır:
/// 1. Metnin bütün cümleleri için hazır yapay zekâ kaydı varsa
///    (bkz. V2VoiceLines), kayıtlar sırayla çalınır.
/// 2. Kayıt yoksa (ör. Gemini'nin anlık ipuçları) metin telefonun Türkçe
///    sesiyle (flutter_tts) okunur.
///
/// Ekranlar yalnızca speak / stopSpeaking / playEffect çağırır; hangi
/// katmanın kullanılacağına bu servis karar verir.
class AudioService {
  final FlutterTts _flutterTts = FlutterTts();
  final AudioPlayer _effectPlayer = AudioPlayer();

  // Seslendirme kayıtları bütün AudioService örnekleri arasında ortaktır;
  // böylece ekran değişse bile iki anlatım üst üste binmez.
  static final AudioPlayer _voicePlayer = AudioPlayer();
  static StreamSubscription<void>? _voiceCompleteSub;
  static Completer<void>? _voiceDone;
  static int _speakToken = 0;
  static bool _audioContextSet = false;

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
    await _initVoicePlayer();
  }

  static Future<void> _initVoicePlayer() async {
    try {
      if (!_audioContextSet) {
        // Efekt ve anlatım aynı anda çalabilsin; biri diğerini susturmasın.
        await AudioPlayer.global.setAudioContext(
          AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build(),
        );
        _audioContextSet = true;
      }
      await _voicePlayer.setReleaseMode(ReleaseMode.stop);
      _voiceCompleteSub ??= _voicePlayer.onPlayerComplete.listen((_) {
        _completeVoice();
      });
    } catch (e) {
      debugPrint('AudioService seslendirme oynatıcısı hatası: $e');
    }
  }

  static void _completeVoice() {
    final done = _voiceDone;
    if (done != null && !done.isCompleted) done.complete();
  }

  Future<void> _safeStopTts() async {
    try {
      await _flutterTts.stop().timeout(const Duration(milliseconds: 500));
    } catch (e) {
      debugPrint('AudioService TTS stop hatası: $e');
    }
  }

  static Future<void> _safeStopVoice() async {
    _completeVoice();
    try {
      await _voicePlayer.stop().timeout(const Duration(milliseconds: 500));
    } catch (e) {
      debugPrint('AudioService seslendirme stop hatası: $e');
    }
  }

  /// Metni cümlelere böler. V2VoiceLines anahtarları da bu kuralla üretildi:
  /// boşluklar sadeleştirilir; '.', '!' veya '?' işaretinden sonra boşluk
  /// geliyorsa cümle biter. İşaretten önce rakam varsa ("1. hane") bölünmez.
  static List<String> splitSentences(String text) {
    final t = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    final result = <String>[];
    var start = 0;
    for (var i = 0; i < t.length; i++) {
      final ch = t[i];
      final isEnd = (ch == '.' || ch == '!' || ch == '?') &&
          i + 1 < t.length &&
          t[i + 1] == ' ' &&
          !(i > 0 && RegExp(r'[0-9]').hasMatch(t[i - 1]));
      if (isEnd) {
        final s = t.substring(start, i + 1).trim();
        if (s.isNotEmpty) result.add(s);
        start = i + 2;
      }
    }
    if (start < t.length) {
      final s = t.substring(start).trim();
      if (s.isNotEmpty) result.add(s);
    }
    return result;
  }

  /// Metnin bütün cümleleri için kayıt varsa dosya listesini döner, yoksa null.
  static List<String>? voiceFilesFor(String text) {
    final sentences = splitSentences(text);
    if (sentences.isEmpty) return null;
    final files = <String>[];
    for (final s in sentences) {
      final f = V2VoiceLines.files[s];
      if (f == null) return null;
      files.add(f);
    }
    return files;
  }

  /// Kayıtları sırayla çalar. Başarıyla tamamlanırsa ya da yeni bir konuşma
  /// tarafından kesilirse true, oynatma hatası olursa false döner.
  Future<bool> _playVoiceSequence(List<String> files, int token) async {
    try {
      for (final file in files) {
        if (token != _speakToken) return true;
        final done = Completer<void>();
        _voiceDone = done;
        await _voicePlayer.play(AssetSource(file));
        await done.future.timeout(const Duration(seconds: 30), onTimeout: () {});
      }
      return true;
    } catch (e) {
      debugPrint('AudioService kayıt oynatma hatası: $e');
      return false;
    }
  }

  /// Devam eden konuşmayı keser, sonra yeni metni seslendirir.
  /// Sıra sayacı ve kısa bekleme ile hızlı tıklamalarda kilitlenmeyi önler.
  Future<void> speak(String text) async {
    if (text.trim().isEmpty) return;

    final int token = ++_speakToken;
    await _safeStopTts();
    await _safeStopVoice();
    await Future.delayed(const Duration(milliseconds: 80));

    if (token != _speakToken) return;

    final files = voiceFilesFor(text);
    if (files != null) {
      await _initVoicePlayer();
      final ok = await _playVoiceSequence(files, token);
      if (ok || token != _speakToken) return;
    }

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
    await _safeStopVoice();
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
  /// Ortak seslendirme oynatıcısı kapatılmaz, sadece durdurulur.
  Future<void> dispose() async {
    _speakToken++;
    await _safeStopTts();
    await _safeStopVoice();
    try {
      await _effectPlayer.dispose();
    } catch (e) {
      debugPrint('AudioService.dispose hatası: $e');
    }
  }
}
