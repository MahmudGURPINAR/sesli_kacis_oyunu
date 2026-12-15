import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

import '../data/game_data.dart';
import '../data/v2_game_data.dart';

/// Gemini REST API ile oyuna özel, sesli okunmaya uygun ipucu üreten servis.
class GeminiService {
  static const String _endpoint =
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent';

  static const Duration _timeout = Duration(seconds: 10);
  static const Duration _retryDelay = Duration(milliseconds: 1500);
  static const int _maxAttempts = 2;

  static const String _errorMessage =
      'Şu an ipucu sistemine ulaşılamıyor, lütfen internet bağlantını kontrol et.';

  static const String _busyErrorMessage =
      'Yapay zeka sunucusu şu an yoğun, birkaç saniye sonra tekrar dene.';

  static const String _timeoutErrorMessage =
      'Yapay zeka yanıt vermekte gecikti, birkaç saniye sonra tekrar dene.';

  static const String _genericErrorMessage =
      'İpucu şu an oluşturulamadı, lütfen birkaç saniye sonra tekrar dene.';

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
  }) {
    return _requestHint(
      systemPrompt: _buildSystemPrompt(),
      userPrompt: _buildUserPrompt(
        currentStepId: currentStepId,
        solvedObjectIds: solvedObjectIds,
        userQuestion: userQuestion,
      ),
    );
  }

  // ===========================================================================
  // V2: 4 duvarlı oda için gizemli ipucu
  // ===========================================================================

  /// V2'de yapay zekânın oyun dışına çıkmasını engelleyen ve ipuçlarını
  /// çok daha dolaylı tutan kural.
  static const String _v2GuideRule =
      'Sen bu kaçış odası oyununun gizemli ve sabırlı rehberisin. '
      'Oyuncuya en fazla 2 kısa cümlelik, sesli okunmaya uygun, Türkçe ve dolaylı bir dürtme ver. '
      'Kesin kurallar: '
      'Şifreyi, kasanın şifresini, herhangi bir yılı ya da rakamı ASLA söyleme. '
      'Hangi eşyanın tam olarak nerede kullanılacağını, bir nesnenin altında, içinde '
      'ya da arkasında ne olduğunu ASLA doğrudan söyleme. '
      '"Lambayı kaldır", "kitaptaki tarih şifredir" gibi doğrudan talimat verme. '
      'Bunun yerine oyuncunun dikkatini doğru yöne çeken, merak uyandıran ima cümleleri kur. '
      'Örnek ton: "Masadaki nesneleri tek tek yoklamakta fayda var, aradığın şey tam '
      'burnunun dibinde saklı olabilir." ya da "Az önce incelediğin sayfalarda gözden '
      'kaçırdığın bir ayrıntı olabilir." '
      'Oyuncu oyun dışı (hava durumu, ders, sohbet vb.) herhangi bir şey sorarsa '
      'kesinlikle cevap verme ve sadece şu cümleyi dön: '
      'Ben sadece bu odadan kaçmana yardım edebilirim.';

  static const Map<String, String> _v2FlagLabels = {
    'letter_read': 'Masadaki kapanış notu okundu',
    'lamp_lifted': 'Gaz lambası kaldırıldı',
    'brass_key_taken': 'Küçük pirinç anahtar alındı',
    'cabinet_unlocked': 'Camlı dolap açıldı',
    'book_read': 'Dolaptaki kitap okundu',
    'painting_opened': 'Tablo yana açıldı ve kasa ortaya çıktı',
    'safe_unlocked': 'Çelik kasa açıldı',
    'iron_key_taken': 'Büyük demir anahtar alındı',
    'door_unlocked': 'Çıkış kapısı açıldı',
  };

  /// Sıradaki eksik bayrağa ulaşmak için oyuncunun gitmesi gereken duvar.
  static const Map<String, String> _v2FlagWalls = {
    'letter_read': 'wall_desk',
    'lamp_lifted': 'wall_desk',
    'brass_key_taken': 'wall_desk',
    'cabinet_unlocked': 'wall_cabinet',
    'book_read': 'wall_cabinet',
    'painting_opened': 'wall_painting',
    'safe_unlocked': 'wall_painting',
    'iron_key_taken': 'wall_painting',
    'door_unlocked': 'wall_door',
  };

  /// [currentWallId]: Oyuncunun önünde durduğu duvar (örn. 'wall_desk')
  /// [isZoomedIn]: Oyuncu duvara yaklaşmış (yakın çekimde) mi
  /// [activeFlags]: Şu ana kadar kazanılan ilerleme bayrakları
  /// [inventoryIds]: Cepteki eşyaların id listesi (örn. ['item_brass_key'])
  Future<String> getV2Hint({
    required String currentWallId,
    required bool isZoomedIn,
    required List<String> activeFlags,
    required List<String> inventoryIds,
  }) {
    return _requestHint(
      systemPrompt: _buildV2SystemPrompt(),
      userPrompt: _buildV2UserPrompt(
        currentWallId: currentWallId,
        isZoomedIn: isZoomedIn,
        activeFlags: activeFlags,
        inventoryIds: inventoryIds,
      ),
    );
  }

  String _buildV2SystemPrompt() {
    final buffer = StringBuffer()
      ..writeln(_v2GuideRule)
      ..writeln()
      ..writeln('Oyunun senaryosu ve çözümü (sadece senin bilmen için, oyuncuya asla doğrudan söyleme):')
      ..writeln(V2GameData.fullScenarioForAI)
      ..writeln()
      ..writeln('Yanıtın sesli okunacak: madde işareti, yıldız, emoji, tırnak veya başlık kullanma, '
          'sadece düz Türkçe cümleler yaz.');
    return buffer.toString();
  }

  String _buildV2UserPrompt({
    required String currentWallId,
    required bool isZoomedIn,
    required List<String> activeFlags,
    required List<String> inventoryIds,
  }) {
    final wallName = V2GameData.getWallById(currentWallId)?.name ?? currentWallId;

    final doneLabels = V2GameData.flagOrder
        .where(activeFlags.contains)
        .map((f) => _v2FlagLabels[f] ?? f)
        .toList();

    final itemNames = inventoryIds
        .map((id) => V2GameData.getItemById(id)?.name ?? id)
        .toList();

    String? nextFlag;
    for (final flag in V2GameData.flagOrder) {
      if (!activeFlags.contains(flag)) {
        nextFlag = flag;
        break;
      }
    }

    final buffer = StringBuffer()
      ..writeln('Oyuncunun durumu:')
      ..writeln('- Önünde durduğu yer: $wallName '
          '(${isZoomedIn ? 'yakın çekimde, alt nesneleri inceliyor' : 'oda görünümünde, duvara henüz yaklaşmadı'}).')
      ..writeln('- Yapılanlar: ${doneLabels.isEmpty ? 'henüz hiçbir şey' : doneLabels.join(', ')}.')
      ..writeln('- Cebindekiler: ${itemNames.isEmpty ? 'boş' : itemNames.join(', ')}.');

    if (nextFlag == null) {
      buffer.writeln('Oyuncu tüm adımları tamamladı; kısa ve sıcak bir cümleyle dışarı çıkmasını öner.');
    } else {
      final targetWallId = _v2FlagWalls[nextFlag];
      final targetWallName =
          V2GameData.getWallById(targetWallId ?? '')?.name ?? 'odanın başka bir köşesi';
      final isOnTargetWall = targetWallId == currentWallId;
      buffer
        ..writeln('Sıradaki adım (gizli bağlam): ${V2GameData.hintContexts[nextFlag] ?? ''}')
        ..writeln(isOnTargetWall
            ? 'Oyuncu doğru duvarın önünde. '
                '${isZoomedIn ? 'Yakın çekimdeki ayrıntılara dikkatini çek.' : 'Duvara yaklaşıp ayrıntılara bakmasını ima et.'}'
            : 'Oyuncu yanlış duvarın önünde; doğru yer $targetWallName. '
                'Duvarın adını doğrudan söylemeden, odanın başka bir köşesini yoklamasını ima et.');
    }
    buffer.writeln('Oyuncu bir soru sormadı, sadece ipucu istiyor. '
        'Kurallara uyarak en fazla 2 kısa cümlelik gizemli bir dürtme ver.');
    return buffer.toString();
  }

  // ===========================================================================
  // Ortak istek gönderici (V1 ve V2): 10 sn timeout, 503/429 için 1 kez
  // yeniden deneme ve ayrı hata mesajları.
  // ===========================================================================
  Future<String> _requestHint({
    required String systemPrompt,
    required String userPrompt,
  }) async {
    try {
      final String? apiKey = dotenv.env['GEMINI_API_KEY'];
      if (apiKey == null || apiKey.trim().isEmpty) {
        debugPrint('GeminiService: GEMINI_API_KEY bulunamadı (.env kontrol et).');
        return _errorMessage;
      }

      final body = jsonEncode({
        'systemInstruction': {
          'parts': [
            {'text': systemPrompt},
          ],
        },
        'contents': [
          {
            'role': 'user',
            'parts': [
              {'text': userPrompt},
            ],
          },
        ],
        'generationConfig': {
          'temperature': 0.4,
          'maxOutputTokens': 150,
        },
      });

      http.Response? response;
      for (int attempt = 1; attempt <= _maxAttempts; attempt++) {
        response = await http
            .post(
              Uri.parse(_endpoint),
              headers: {
                'Content-Type': 'application/json',
                'x-goog-api-key': apiKey.trim(),
              },
              body: body,
            )
            .timeout(_timeout);

        final isBusy = response.statusCode == 503 || response.statusCode == 429;
        if (isBusy && attempt < _maxAttempts) {
          debugPrint(
            'GeminiService HTTP ${response.statusCode}, '
            '${_retryDelay.inMilliseconds} ms sonra yeniden deneniyor...',
          );
          await Future<void>.delayed(_retryDelay);
          continue;
        }
        break;
      }

      if (response == null) {
        return _errorMessage;
      }

      if (response.statusCode == 503 || response.statusCode == 429) {
        debugPrint(
          'GeminiService HTTP ${response.statusCode}: ${response.body}',
        );
        return _busyErrorMessage;
      }

      if (response.statusCode != 200) {
        debugPrint(
          'GeminiService HTTP ${response.statusCode}: ${response.body}',
        );
        return _genericErrorMessage;
      }

      final hint = _extractText(utf8.decode(response.bodyBytes));
      return hint.isEmpty ? _genericErrorMessage : hint;
    } on TimeoutException catch (e) {
      debugPrint('GeminiService zaman aşımı: $e');
      return _timeoutErrorMessage;
    } on SocketException catch (e) {
      debugPrint('GeminiService bağlantı hatası: $e');
      return _errorMessage;
    } on http.ClientException catch (e) {
      debugPrint('GeminiService istemci/ağ hatası: $e');
      return _errorMessage;
    } catch (e) {
      debugPrint('GeminiService hatası: $e');
      return _genericErrorMessage;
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
