import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../data/v2_voice_lines.dart';

// --- BÖLÜM: HİBRİT SESLENDİRME VE SES EFEKTİ SERVİSİ ---

/// Görme engelli modu için seslendirme ve assets/sounds/ altındaki .mp3 ses
/// efektlerini yöneten hibrit ses servisi.
///
/// Seslendirme iki katmanlı çalışır:
/// 1. Metnin bütün cümleleri için V2VoiceLines tablosunda hazır ses kaydı varsa
///    kayıtlar sırayla çalınır.
/// 2. Herhangi bir cümlenin kaydı yoksa (örn. Gemini'nin anlık ipuçları) metin
///    cihazın yerel Türkçe ses sentezleyicisi (flutter_tts) ile okunur.
///
/// Ses efektleri (SFX) anlatımdan ayrı bir oynatıcı kanalında yürütülür.
class AudioService {
  // --- BÖLÜM: OYNATICI KANALLARI VE ORTAK ANLATIM DURUMU ---

  // Yedek cihaz sesi (TTS) motoru ve ses efektleri (SFX) için ayrılmış yerel oynatıcı.
  final FlutterTts _flutterTts = FlutterTts();
  final AudioPlayer _effectPlayer = AudioPlayer();

  // Hazır seslendirme kayıtları tüm ekranlar arasında tek bir ortak kanaldan oynatılır;
  // böylece ekran geçişlerinde iki anlatım üst üste binmez.
  static final AudioPlayer _voicePlayer = AudioPlayer();
  static StreamSubscription<void>? _voiceCompleteSub;
  static Completer<void>? _voiceDone;
  // Hızlı tıklamalarda eski konuşma çağrılarını iptal etmek için artan sıra sayacı.
  static int _speakToken = 0;
  // Ses efektleri ile seslendirmenin aynı anda karışabilmesi için global ses bağlamı bayrağı.
  static bool _audioContextSet = false;

  // --- BÖLÜM: BAŞLATMA VE KANAL YAPILANDIRMASI ---

  /// Cihaz TTS ayarlarını (Türkçe, hız 0.5, ses 1.0, ton 1.0) ve oynatıcı kanallarını hazırlar.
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

  /// Ortak seslendirme oynatıcısını ve çoklu kanal ses odak (mixWithOthers) ayarını başlatır.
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

  /// Oynatılan mevcut ses dosyasının bittiğini bekleyen Completer nesnesini tamamlar.
  static void _completeVoice() {
    final done = _voiceDone;
    if (done != null && !done.isCompleted) done.complete();
  }

  /// TTS motorunu askıda kalma riskine karşı 500 ms zaman aşımı korumasıyla durdurur.
  Future<void> _safeStopTts() async {
    try {
      await _flutterTts.stop().timeout(const Duration(milliseconds: 500));
    } catch (e) {
      debugPrint('AudioService TTS stop hatası: $e');
    }
  }

  /// Hazır MP3 anlatım kanalını ve aktif bekleme kilidini güvenli biçimde sonlandırır.
  static Future<void> _safeStopVoice() async {
    _completeVoice();
    try {
      await _voicePlayer.stop().timeout(const Duration(milliseconds: 500));
    } catch (e) {
      debugPrint('AudioService seslendirme stop hatası: $e');
    }
  }

  // --- BÖLÜM: CÜMLE AYRIŞTIRMA VE HAZIR SES KAYDI EŞLEŞTİRME ---

  /// Metni cümlelere böler. V2VoiceLines anahtarları da bu kuralla üretilmiştir:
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

  /// Metnin bütün cümleleri için V2VoiceLines kaydı varsa dosya listesini döner, biri bile eksikse null döner.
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

  /// Eşleşen MP3 kayıtlarını sırayla oynatır; yeni bir speak() çağrısı geldiğinde erken durur.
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

  // --- BÖLÜM: SESLENDİRME, SES EFEKTİ (SFX) VE KAYNAK TEMİZLİĞİ ---

  /// Devam eden konuşmayı keser; önce hazır MP3 kayıtlarını arar, bulunamazsa cihaz TTS motoruna düşer.
  Future<void> speak(String text) async {
    if (text.trim().isEmpty) return;

    // Sıra sayacı ve kısa bekleme ile hızlı tıklamalarda motor kilitlenmesini önler.
    final int token = ++_speakToken;
    await _safeStopTts();
    await _safeStopVoice();
    await Future.delayed(const Duration(milliseconds: 80));

    if (token != _speakToken) return;

    // Tüm cümleler hazır ses tablosunda varsa MP3 kayıtlarını sırayla oynatır.
    final files = voiceFilesFor(text);
    if (files != null) {
      await _initVoicePlayer();
      final ok = await _playVoiceSequence(files, token);
      if (ok || token != _speakToken) return;
    }

    // Hazır kayıt yoksa (örn. dinamik Gemini ipuçları) cihazın Türkçe TTS sesiyle okur.
    try {
      await _flutterTts.speak(text);
    } catch (e) {
      debugPrint('AudioService.speak hatası: $e');
    }
  }

  /// Hem TTS hem hazır kayıt oynatımını anında durdurur.
  Future<void> stopSpeaking() async {
    _speakToken++;
    await _safeStopTts();
    await _safeStopVoice();
  }

  /// Ayrı efekt kanalında assets/sounds/ altındaki .mp3 ses efektini çalar (örn. playEffect('tap.mp3')).
  Future<void> playEffect(String fileName) async {
    try {
      await _effectPlayer.stop();
      await _effectPlayer.play(AssetSource('sounds/$fileName'));
    } catch (e) {
      debugPrint('AudioService.playEffect hatası: $e');
    }
  }

  /// Ekran kapanırken konuşmayı durdurur ve yerel ses efekti oynatıcısını serbest bırakır.
  /// Ortak seslendirme oynatıcısı kapatılmaz, yalnızca durdurulur.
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
