import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

import '../data/game_data.dart';

/// Gemini REST API ile oyuna özel, sesli okunmaya uygun ipucu üreten servis.
class GeminiService {
  static const String _endpoint =
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent';

  static const Duration _timeout = Duration(seconds: 10);

  static const String _errorMessage =
      'Şu an ipucu sistemine ulaşılamıyor, lütfen internet bağlantını kontrol et.';

  /// Yapay zekânın oyun dışına çıkmasını engelleyen ana kural.
  static const String _guideRule =
      'Sen sadece bu kaçış odası oyununun rehberisin. '
      'Oyuncuya cevabı veya şifreyi doğrudan söylemeden, sesli okunmaya uygun, '
      'en fazla 2 cümlelik Türkçe ve yönlendirici bir ipucu ver. '
      'Oyuncu oyun dışı (hava durumu, ders, sohbet vb.) herhangi bir şey sorarsa '
      'kesinlikle cevap verme ve sadece şu cümleyi dön: '
      'Ben sadece bu odadan kaçmana yardım edebilirim.';

  /// [currentStepId]: Oyuncunun şu an bulunduğu / takıldığı nesne (örn. 'obj_2')
  /// [solvedObjectIds]: Çözülmüş nesnelerin id listesi (örn. ['obj_1'])
  /// [userQuestion]: Oyuncunun sorduğu soru (yoksa genel ipucu verilir)
  Future<String> getHint({
    required String currentStepId,
    required List<String> solvedObjectIds,
    String? userQuestion,
  }) async {
    try {
      final String? apiKey = dotenv.env['GEMINI_API_KEY'];
      if (apiKey == null || apiKey.trim().isEmpty) {
        debugPrint('GeminiService: GEMINI_API_KEY bulunamadı (.env kontrol et).');
        return _errorMessage;
      }

      final body = jsonEncode({
        'system_instruction': {
          'parts': [
            {'text': _buildSystemPrompt()},
          ],
        },
        'contents': [
          {
            'role': 'user',
            'parts': [
              {
                'text': _buildUserPrompt(
                  currentStepId: currentStepId,
                  solvedObjectIds: solvedObjectIds,
                  userQuestion: userQuestion,
                ),
              },
            ],
          },
        ],
        'generationConfig': {
          'temperature': 0.7,
          'maxOutputTokens': 256,
          // Düşünme modunu kapatır: yanıt hızlanır ve 10 sn sınırına rahat sığar.
          'thinkingConfig': {'thinkingBudget': 0},
        },
      });

      final response = await http
          .post(
            Uri.parse(_endpoint),
            headers: {
              'Content-Type': 'application/json; charset=utf-8',
              'x-goog-api-key': apiKey.trim(),
            },
            body: body,
          )
          .timeout(_timeout);

      if (response.statusCode != 200) {
        debugPrint('GeminiService HTTP ${response.statusCode}: ${response.body}');
        return _errorMessage;
      }

      final hint = _extractText(utf8.decode(response.bodyBytes));
      return hint.isEmpty ? _errorMessage : hint;
    } catch (e) {
      // Timeout, internet yok, .env yüklenmemiş, JSON hatası vb. hepsi buraya düşer.
      debugPrint('GeminiService hatası: $e');
      return _errorMessage;
    }
  }

  String _buildSystemPrompt() {
    final buffer = StringBuffer()
      ..writeln(_guideRule)
      ..writeln()
      ..writeln('Oyunun senaryosu:')
      ..writeln(GameData.fullScenarioForAI)
      ..writeln()
      ..writeln('Nesnelere ait çözüm detayları (sadece senin bilmen için, oyuncuya doğrudan söyleme):');
    for (final obj in GameData.objects) {
      buffer.writeln('- ${obj.id} (${obj.name}): ${obj.hintContext}');
    }
    buffer
      ..writeln()
      ..writeln('Yanıtın sesli okunacak: madde işareti, yıldız, emoji veya başlık kullanma, '
          'sadece düz Türkçe cümleler yaz.');
    return buffer.toString();
  }

  String _buildUserPrompt({
    required String currentStepId,
    required List<String> solvedObjectIds,
    String? userQuestion,
  }) {
    final current = _findObject(currentStepId);
    final solvedNames = GameData.objects
        .where((o) => solvedObjectIds.contains(o.id))
        .map((o) => o.name)
        .toList();
    PuzzleObject? nextStep;
    for (final o in GameData.objects) {
      if (!solvedObjectIds.contains(o.id)) {
        nextStep = o;
        break;
      }
    }

    final question = (userQuestion == null || userQuestion.trim().isEmpty)
        ? 'Oyuncu bir soru sormadı, sadece ipucu istiyor.'
        : 'Oyuncunun sorusu: ${userQuestion.trim()}';

    return 'Oyuncunun şu an bulunduğu nesne: '
        '${current != null ? '${current.name} ($currentStepId)' : currentStepId}.\n'
        'Çözülen nesneler: ${solvedNames.isEmpty ? 'henüz hiçbiri' : solvedNames.join(', ')}.\n'
        'Sıradaki çözülmesi gereken adım: '
        '${nextStep != null ? '${nextStep.name} (${nextStep.id})' : 'yok, tüm adımlar çözüldü'}.\n'
        '$question';
  }

  PuzzleObject? _findObject(String id) {
    for (final o in GameData.objects) {
      if (o.id == id) return o;
    }
    return null;
  }

  String _extractText(String responseBody) {
    final data = jsonDecode(responseBody) as Map<String, dynamic>;
    final candidates = data['candidates'] as List<dynamic>?;
    if (candidates == null || candidates.isEmpty) return '';
    final content = (candidates.first as Map<String, dynamic>)['content']
        as Map<String, dynamic>?;
    final parts = content?['parts'] as List<dynamic>?;
    if (parts == null) return '';
    final text = parts
        .map((p) => (p as Map<String, dynamic>)['text']?.toString() ?? '')
        .join(' ');
    // Sesli okumayı bozabilecek markdown işaretlerini temizle.
    return text.replaceAll(RegExp(r'[*#_`]'), '').replaceAll(RegExp(r'\s+'), ' ').trim();
  }
}
