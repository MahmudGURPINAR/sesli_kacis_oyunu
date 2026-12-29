import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../data/game_data.dart';
import '../data/v2_game_data.dart';

// --- BÖLÜM: GEMİNİ REST API YAPILANDIRMASI VE HATA MESAJLARI ---

const String _apiKey = String.fromEnvironment(
  'GEMINI_API_KEY',
  defaultValue: '',
);

/// Gemini REST API ile oyuna özel, sesli okunmaya uygun ipucu üreten servis.
class GeminiService {
  // Kullanılan Gemini modeline ait v1beta generateContent uç noktası.
  static const String _endpoint =
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent';

  // İstek zaman aşımı, yoğunluk durumunda yeniden deneme bekleme süresi ve azami deneme sayısı.
  static const Duration _timeout = Duration(seconds: 10);
  static const Duration _retryDelay = Duration(milliseconds: 1500);
  static const int _maxAttempts = 2;

  // Ağ, sunucu yoğunluğu, zaman aşımı ve genel durumlar için kullanıcıya dönülen Türkçe hata mesajları.
  static const String _errorMessage =
      'Şu an ipucu sistemine ulaşılamıyor, lütfen internet bağlantını kontrol et.';

  static const String _busyErrorMessage =
      'Yapay zeka sunucusu şu an yoğun, birkaç saniye sonra tekrar dene.';

  static const String _timeoutErrorMessage =
      'Yapay zeka yanıt vermekte gecikti, birkaç saniye sonra tekrar dene.';

  static const String _genericErrorMessage =
      'İpucu şu an oluşturulamadı, lütfen birkaç saniye sonra tekrar dene.';

  static const String _unconfiguredHintMessage =
      'Kütüphanenin rehberi bu sürümde çevrimdışı olduğu için canlı ipucu verilemiyor. '
      'Odadaki nesneleri ve notları dikkatlice yeniden inceleyerek yolunu bulabilirsin.';

  // --- BÖLÜM: V1 İPUCU AKIŞI (GERİYE DÖNÜK UYUMLULUK) ---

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

  // --- BÖLÜM: V2 SİSTEM TALİMATI (ROL, UZUNLUK VE SPOILER KISITLAMALARI) ---

  /// V2'de yapay zekânın rolünü, en fazla 2 cümlelik yanıt uzunluğunu, şifre/yer
  /// sızdırmama kurallarını ve oyun dışı soru reddini belirleyen sistem kuralı.
  static const String _v2GuideRule =
      'Sen bu kaçış odası oyununun gizemli ve sabırlı rehberisin. '
      'Oyuncuya en fazla 2 kısa cümlelik, sesli okunmaya uygun, Türkçe ve dolaylı bir dürtme ver. '
      'Kesin kurallar: '
      'Şifreyi, kasanın şifresini, herhangi bir yılı ya da rakamı ASLA söyleme. '
      'Hangi eşyanın tam olarak nerede kullanılacağını, bir nesnenin altında, içinde '
      'ya da arkasında ne olduğunu ASLA doğrudan söyleme. '
      '"Lambayı kaldır", "kitaptaki tarih şifredir" gibi doğrudan talimat verme. '
      'Oyuncunun zaten tamamladığı aşamalara (örneğin dolap açıldıysa veya kitap okunduysa masaya) '
      'KESİNLİKLE geri yönlendirme; yalnızca verilen sıradaki hedefe göre 1-2 cümlelik gizemli dürtme ver. '
      'Bunun yerine oyuncunun dikkatini doğru yöne çeken, merak uyandıran ima cümleleri kur. '
      'Örnek ton: "Masadaki nesneleri tek tek yoklamakta fayda var, aradığın şey tam '
      'burnunun dibinde saklı olabilir." ya da "Az önce incelediğin sayfalarda gözden '
      'kaçırdığın bir ayrıntı olabilir." '
      'Oyuncu oyun dışı (hava durumu, ders, sohbet vb.) herhangi bir şey sorarsa '
      'kesinlikle cevap verme ve sadece şu cümleyi dön: '
      'Ben sadece bu odadan kaçmana yardım edebilirim.';

  // İlerleme bayraklarının kullanıcı bağlamında okunabilir Türkçe açıklamaları.
  static const Map<String, String> _v2FlagLabels = {
    'letter_read': 'Masadaki kapanış notu okundu',
    'lamp_lifted': 'Gaz lambası kaldırıldı',
    'brass_key_taken': 'Küçük pirinç anahtar alındı',
    'cabinet_unlocked': 'Kitap dolabı açıldı',
    'book_read': 'Dolaptaki kitap okundu',
    'painting_opened': 'Tablo yana açıldı ve kasa ortaya çıktı',
    'safe_unlocked': 'Çelik kasa açıldı',
    'iron_key_taken': 'Büyük demir anahtar alındı',
    'door_unlocked': 'Çıkış kapısı açıldı',
  };

  /// V2 oyunu için oyuncunun bulunduğu duvar, yakın çekim durumu, bayraklar ve envantere göre ipucu üretir.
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

  /// V2 sistem talimatını, tam oyun senaryosunu ve sesli okuma biçim kurallarını birleştirir.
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

  // --- BÖLÜM: V2 İLERLEME ANALİZİ (EN İLERİ AŞAMADAN GERİYE DOĞRU) VE KULLANICI BAĞLAMI ---

  /// Aktif bayrakları ve envanteri en ileri aşamadan geriye doğru değerlendirerek
  /// oyuncunun bir sonraki gerçek hedefini belirler; önceki adımlara geri yönlendirmeyi önler.
  ({String targetWallId, String goalContext, bool isCompleted})
      _resolveV2NextStep({
    required Set<String> flags,
    required Set<String> inventory,
  }) {
    final bool hasIronKey =
        flags.contains(V2GameData.flagIronKeyTaken) ||
        inventory.contains(V2GameData.itemIronKey);
    final bool hasBrassKey =
        flags.contains(V2GameData.flagBrassKeyTaken) ||
        inventory.contains(V2GameData.itemBrassKey);

    // 1. Kapı zaten açıldı
    if (flags.contains(V2GameData.flagDoorUnlocked)) {
      return (
        targetWallId: V2GameData.wallDoor,
        goalContext:
            'Oyun zaten bitmek üzere; kapı açıldı. Kısa ve sıcak bir cümleyle dışarı çıkmasını öner.',
        isCompleted: true,
      );
    }

    // 2. Demir anahtar alındı / envanterde -> Kapı kilidini açma aşaması
    if (hasIronKey) {
      return (
        targetWallId: V2GameData.wallDoor,
        goalContext:
            'Sıradaki hedef: Çıkış kapısındaki ağır kilidi elindeki büyük anahtarla açmak. '
            'Anahtarın veya kapının adını açıkça söylemeden, elindeki ağır anahtarın odanın '
            'çıkışındaki büyük kilide yakışacağını ima et. Oyuncuyu asla eski aşamalara geri gönderme.',
        isCompleted: false,
      );
    }

    // 3. Kasa açıldı ama demir anahtar henüz alınmadı
    if (flags.contains(V2GameData.flagSafeUnlocked)) {
      return (
        targetWallId: V2GameData.wallPainting,
        goalContext:
            'Sıradaki hedef: Açılmış çelik kasanın içindeki büyük anahtarı almak. '
            'Kasanın içinde bekleyen ağır nesneye dikkatini çek.',
        isCompleted: false,
      );
    }

    // 4. Tablo açıldı VE kitap okundu -> Kasa şifresi aşaması
    if (flags.contains(V2GameData.flagPaintingOpened) &&
        flags.contains(V2GameData.flagBookRead)) {
      return (
        targetWallId: V2GameData.wallPainting,
        goalContext:
            'Sıradaki hedef: Daha önce okuduğu kayıttaki ve sayfa kenarındaki ayrıntıyı '
            'tablonun arkasındaki şifreli mekanizmada kullanmak. '
            '1894 yılını, herhangi bir rakamı veya şifre kelimesini ASLA söyleme; '
            'oyuncuyu yalnızca okuduğu sayfalardaki detayı hatırlamaya yönlendir. '
            'Oyuncuyu ASLA masaya geri gönderme.',
        isCompleted: false,
      );
    }

    // 5. Tablo açıldı AMA kitap henüz okunmadı
    if (flags.contains(V2GameData.flagPaintingOpened)) {
      if (flags.contains(V2GameData.flagCabinetUnlocked)) {
        return (
          targetWallId: V2GameData.wallCabinet,
          goalContext:
              'Kasa ortaya çıktı ama şifreyi bulduracak kayıt henüz okunmadı. '
              'Sıradaki hedef: Açılmış dolabın içindeki eski kitabı inceleyip okumak. '
              'Oyuncuyu asla masaya geri gönderme.',
          isCompleted: false,
        );
      }
      if (hasBrassKey) {
        return (
          targetWallId: V2GameData.wallCabinet,
          goalContext:
              'Kasa ortaya çıktı ama şifre ipucu henüz okunmadı. '
              'Sıradaki hedef: Elindeki küçük anahtarı kilitli dolapta kullanmak.',
          isCompleted: false,
        );
      }
      if (flags.contains(V2GameData.flagLampLifted)) {
        return (
          targetWallId: V2GameData.wallDesk,
          goalContext:
              'Kasa ortaya çıktı ama şifre ipucu henüz okunmadı. '
              'Sıradaki hedef: Masadaki kaldırılmış lambanın altında parlayan küçük nesneyi almak.',
          isCompleted: false,
        );
      }
      return (
        targetWallId: V2GameData.wallDesk,
        goalContext:
            'Kasa ortaya çıktı ama şifreye götürecek ipucu henüz bulunmadı. '
            'Sıradaki hedef: Masadaki nesneleri ve notu dikkatlice incelemek.',
        isCompleted: false,
      );
    }

    // 6. Kitap okundu AMA tablo henüz açılmadı
    if (flags.contains(V2GameData.flagBookRead)) {
      return (
        targetWallId: V2GameData.wallPainting,
        goalContext:
            'Kitap incelendi; sıradaki hedef odanın başka bir duvarında gözden kaçan, '
            'kenarı hafif ayrılmış veya arkasında gizli bir şey saklayabilecek yüzeyi '
            'yakından incelemek. Oyuncuyu ASLA masaya geri gönderme.',
        isCompleted: false,
      );
    }

    // 7. Dolap açıldı AMA kitap henüz okunmadı
    if (flags.contains(V2GameData.flagCabinetUnlocked)) {
      return (
        targetWallId: V2GameData.wallCabinet,
        goalContext:
            'Kitap dolabı açıldı; sıradaki hedef açılmış dolabın içindeki eski kitabı okumak. '
            'Oyuncuyu ASLA masaya geri gönderme.',
        isCompleted: false,
      );
    }

    // 8. Pirinç anahtar alındı / envanterde
    if (hasBrassKey) {
      return (
        targetWallId: V2GameData.wallCabinet,
        goalContext:
            'Oyuncunun cebinde/envanterinde küçük bir anahtar var. Sıradaki hedef: '
            'Elindeki küçük ve zarif anahtarı odadaki kilitli bir yerde denemek.',
        isCompleted: false,
      );
    }

    // 9. Lamba kaldırıldı ama pirinç anahtar alınmadı
    if (flags.contains(V2GameData.flagLampLifted)) {
      return (
        targetWallId: V2GameData.wallDesk,
        goalContext:
            'Masadaki gaz lambası kaldırıldı. Sıradaki hedef: Kaldırılan lambanın altında '
            'parlayan küçük nesneyi alıp cebine koymak.',
        isCompleted: false,
      );
    }

    // 10. Başlangıç
    return (
      targetWallId: V2GameData.wallDesk,
      goalContext:
          'Sıradaki hedef: Çalışma masasındaki notu ve masanın üstündeki nesneleri dikkatlice incelemek.',
      isCompleted: false,
    );
  }

  /// Oyuncunun anlık konumunu, tamamlanan adımlarını, envanterini ve çözümlenen tek hedefi
  /// kullanıcı istemi (User Prompt) metnine dönüştürür.
  String _buildV2UserPrompt({
    required String currentWallId,
    required bool isZoomedIn,
    required List<String> activeFlags,
    required List<String> inventoryIds,
  }) {
    final wallName = V2GameData.getWallById(currentWallId)?.name ?? currentWallId;
    final Set<String> flagSet = activeFlags.toSet();
    final Set<String> inventorySet = inventoryIds.toSet();

    final doneLabels = V2GameData.flagOrder
        .where(flagSet.contains)
        .map((f) => _v2FlagLabels[f] ?? f)
        .toList();

    final itemNames = inventoryIds
        .map((id) => V2GameData.getItemById(id)?.name ?? id)
        .toList();

    final resolved = _resolveV2NextStep(
      flags: flagSet,
      inventory: inventorySet,
    );

    final buffer = StringBuffer()
      ..writeln('Oyuncunun durumu:')
      ..writeln('- Önünde durduğu yer: $wallName '
          '(${isZoomedIn ? 'yakın çekimde, alt nesneleri inceliyor' : 'oda görünümünde, duvara henüz yaklaşmadı'}).')
      ..writeln('- Şu ana kadar tamamlanan adımlar (bunlara ASLA geri yönlendirme): '
          '${doneLabels.isEmpty ? 'henüz hiçbir şey' : doneLabels.join(', ')}.')
      ..writeln('- Cebindekiler: ${itemNames.isEmpty ? 'boş' : itemNames.join(', ')}.');

    if (resolved.isCompleted) {
      buffer.writeln(resolved.goalContext);
    } else {
      final targetWallName =
          V2GameData.getWallById(resolved.targetWallId)?.name ??
          'odanın başka bir köşesi';
      final bool isOnTargetWall = resolved.targetWallId == currentWallId;
      buffer
        ..writeln('Sıradaki tek hedef (gizli bağlam): ${resolved.goalContext}')
        ..writeln(isOnTargetWall
            ? 'Oyuncu doğru bölümün önünde. '
                '${isZoomedIn ? 'Yakın çekimdeki ayrıntılara dikkatini çek.' : 'Yaklaşıp ayrıntılara bakmasını ima et.'}'
            : 'Oyuncu şu an odanın farklı bir bölümünün önünde; hedef yer $targetWallName. '
                'Bölümün adını doğrudan söylemeden, odanın başka bir köşesine yönelmesini ima et.');
    }
    buffer.writeln('Oyuncu bir soru sormadı, sadece ipucu istiyor. '
        'Kurallara uyarak yalnızca verilen sıradaki hedefe göre en fazla 2 kısa cümlelik gizemli bir dürtme ver.');
    return buffer.toString();
  }

  // --- BÖLÜM: HTTP POST İSTEĞİ, ZAMAN AŞIMI, YENİDEN DENEME VE HATA YÖNETİMİ ---

  /// Derleme zamanında verilen API anahtarını doğrular ve JSON gövdesini Gemini REST API'ye gönderir;
  /// 10 sn zaman aşımı, HTTP 503/429 için 1 kez yeniden deneme ve ayrıştırılmış hata yönetimi uygular.
  Future<String> _requestHint({
    required String systemPrompt,
    required String userPrompt,
  }) async {
    final String apiKey = _apiKey.trim();
    if (apiKey.isEmpty) {
      debugPrint(
        'GeminiService: GEMINI_API_KEY tanımlı değil; çevrimdışı ipucu mesajı dönülüyor.',
      );
      return _unconfiguredHintMessage;
    }

    try {

      // Standart Gemini generateContent JSON istek gövdesini oluşturur.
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

      // HTTP POST isteğini 10 saniye zaman aşımıyla gönderir; 503/429 yoğunluk kodunda 1 kez yeniden dener.
      http.Response? response;
      for (int attempt = 1; attempt <= _maxAttempts; attempt++) {
        response = await http
            .post(
              Uri.parse(_endpoint),
              headers: {
                'Content-Type': 'application/json',
                'x-goog-api-key': apiKey,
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

      // Yeniden denemeye rağmen sunucu yoğunluğu sürüyorsa ilgili mesajı döner.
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

      // UTF-8 yanıt gövdesini çözümler ve düz Türkçe ipucu metnini ayıklar.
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

  // --- BÖLÜM: V1 İSTEM OLUŞTURUCULARI VE JSON YANIT AYRIŞTIRICI ---

  /// V1 sürümü için sistem talimatı ve nesne bağlamlarını oluşturur.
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

  /// Gemini JSON yanıtındaki candidates -> content -> parts metnini ayrıştırır ve sesli okumaya hazırlar.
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
