/// Gece Yarısı Kütüphanesi - V2 (4 duvarlı kaçış odası) oyun verileri.
///
/// Ortak sözleşme:
/// - Duvarlar: 'wall_desk', 'wall_cabinet', 'wall_painting', 'wall_door'
/// - Eşyalar: 'item_brass_key', 'item_iron_key'
/// - Bayraklar: 'letter_read', 'lamp_lifted', 'brass_key_taken',
///   'cabinet_unlocked', 'book_read', 'painting_opened', 'safe_unlocked',
///   'iron_key_taken', 'door_unlocked'
/// - Hotspotlar: 'hs_letter', 'hs_lamp', 'hs_brass_key', 'hs_cabinet_lock',
///   'hs_book', 'hs_painting', 'hs_safe_dial', 'hs_iron_key', 'hs_door_lock'
///
/// Geçiş kolaylığı: V2TempData ile aynı isimli yardımcılar (walls, items,
/// getItemById, getWallBlindDescription, getCloseupImagePath,
/// getCloseupStateLabel, getActiveHotspots, paperLetterBgPath, paperBookBgPath)
/// burada da var. V2Wall ayrıca v2ImagePath / blindDescription getter'larını
/// ve fallbackImagePath alanını taşır.
///
/// Hotspot koordinatları 0.0–1.0 oranıdır (x, y sol üst köşe; width, height
/// boyut) ve gerçek 1080x1920 yakın çekim görselleri üzerinde ölçülmüştür
/// (hs_lamp kutusu, lambanın hem ilk yerini hem kaldırılmış yerini kapsar).
/// Ekranda son ince ayar yapılabilir.
library;

class V2Item {
  final String id;
  final String name;
  final String description;
  final String iconPath;

  const V2Item({
    required this.id,
    required this.name,
    required this.description,
    required this.iconPath,
  });
}

class V2Hotspot {
  final String id;
  final String name;
  final String blindDescription;
  final double x;
  final double y;
  final double width;
  final double height;

  const V2Hotspot({
    required this.id,
    required this.name,
    required this.blindDescription,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });
}

class V2Wall {
  final String id;
  final String name;
  final String wallImagePath;
  final String blindWallDescription;
  final List<V2Hotspot> hotspots;

  /// V2 görseli yüklenemezse gösterilecek V1 görseli.
  final String fallbackImagePath;

  const V2Wall({
    required this.id,
    required this.name,
    required this.wallImagePath,
    required this.blindWallDescription,
    required this.hotspots,
    this.fallbackImagePath = 'assets/images/room_bg.png',
  });

  /// V2TempData.V2WallModel ile uyumluluk için.
  String get v2ImagePath => wallImagePath;

  /// V2TempData.V2WallModel ile uyumluluk için.
  String get blindDescription => blindWallDescription;
}

class V2GameData {
  // ---------------------------------------------------------------------------
  // Sabit ID'ler
  // ---------------------------------------------------------------------------
  static const String wallDesk = 'wall_desk';
  static const String wallCabinet = 'wall_cabinet';
  static const String wallPainting = 'wall_painting';
  static const String wallDoor = 'wall_door';

  static const String itemBrassKey = 'item_brass_key';
  static const String itemIronKey = 'item_iron_key';

  static const String flagLetterRead = 'letter_read';
  static const String flagLampLifted = 'lamp_lifted';
  static const String flagBrassKeyTaken = 'brass_key_taken';
  static const String flagCabinetUnlocked = 'cabinet_unlocked';
  static const String flagBookRead = 'book_read';
  static const String flagPaintingOpened = 'painting_opened';
  static const String flagSafeUnlocked = 'safe_unlocked';
  static const String flagIronKeyTaken = 'iron_key_taken';
  static const String flagDoorUnlocked = 'door_unlocked';

  /// Bayrakların oyundaki doğal sırası (ipucu sisteminde "sıradaki adım" için).
  static const List<String> flagOrder = [
    flagLetterRead,
    flagLampLifted,
    flagBrassKeyTaken,
    flagCabinetUnlocked,
    flagBookRead,
    flagPaintingOpened,
    flagSafeUnlocked,
    flagIronKeyTaken,
    flagDoorUnlocked,
  ];

  static const String safePasscode = '1894';

  // ---------------------------------------------------------------------------
  // Ses efektleri (AudioService.playEffect ile çalınır; assets/sounds/ altında)
  // ---------------------------------------------------------------------------
  // V1'den gelen 4 ses
  static const String sfxTap = 'tap.mp3';
  static const String sfxSuccess = 'success.mp3';
  static const String sfxError = 'error.mp3'; // yanlış şifre
  static const String sfxDoorOpen = 'door_open.mp3'; // çıkış kapısı açılınca

  // V2 için istenen 3 ses
  static const String sfxPaper = 'paper.mp3'; // not ya da kitap açılınca
  static const String sfxPickup = 'pickup.mp3'; // anahtar cebe alınınca
  static const String sfxCreak = 'creak.mp3'; // genel gıcırtı (yedek)

  // V2 ayrıştırılmış sesler (önerilen kullanım)
  static const String sfxLamp = 'lamp.mp3'; // gaz lambası kaldırılınca
  static const String sfxCabinetOpen = 'cabinet_open.mp3'; // dolap kilidi açılıp cam kapak aralanınca
  static const String sfxPaintingOpen = 'painting_open.mp3'; // tablo menteşesinden yana açılınca
  static const String sfxDialClick = 'dial_click.mp3'; // şifre ekranında her rakam seçiminde
  static const String sfxSafeOpen = 'safe_open.mp3'; // kasa doğru şifreyle açılınca
  static const String sfxLocked = 'locked.mp3'; // kilitli dolap/kapıya anahtarsız dokununca

  // ---------------------------------------------------------------------------
  // Görsel yolları
  // ---------------------------------------------------------------------------
  static const String _v2 = 'assets/images/v2';

  static const String wallDeskImage = '$_v2/wall_desk.png';
  static const String wallCabinetImage = '$_v2/wall_cabinet.png';
  static const String wallPaintingImage = '$_v2/wall_painting.png';
  static const String wallDoorImage = '$_v2/wall_door.png';

  static const String deskCloseupImage = '$_v2/desk_closeup.png';
  static const String deskLampLiftedImage = '$_v2/desk_lamp_lifted.png';
  static const String deskLampEmptyImage = '$_v2/desk_lamp_empty.png';
  static const String cabinetClosedCloseupImage = '$_v2/cabinet_closed_closeup.png';
  static const String cabinetOpenCloseupImage = '$_v2/cabinet_open_closeup.png';
  static const String paintingSafeClosedImage = '$_v2/painting_safe_closed.png';
  static const String paintingSafeOpenImage = '$_v2/painting_safe_open.png';
  static const String paintingSafeEmptyImage = '$_v2/painting_safe_empty.png';
  static const String doorCloseupImage = '$_v2/door_closeup.png';

  static const String paperLetterBgPath = '$_v2/paper_letter_bg.png';
  static const String paperBookBgPath = '$_v2/paper_book_bg.png';

  static const String iconBrassKeyPath = '$_v2/icon_brass_key.png';
  static const String iconIronKeyPath = '$_v2/icon_iron_key.png';

  /// Giriş ve zafer ekranlarında V1 görselleri kullanılmaya devam ediyor.
  static const String homeBgPath = 'assets/images/room_bg.png';
  static const String victoryBgPath = 'assets/images/victory_bg.png';

  // ---------------------------------------------------------------------------
  // Açılış, hikaye ve zafer metinleri
  // ---------------------------------------------------------------------------
  static const String gameTitle = 'Gece Yarısı Kütüphanesi';

  static const String homeBlindPrompt =
      'Gece Yarısı Kütüphanesi. Görme engelli moduna geçmek için ekrana uzun bas.';

  /// Standart modda açılışta bir kez okunur. Kontrol talimatı içermez.
  static const String storyIntroVisual =
      'Eski şehir kütüphanesinde ders çalışırken uyuyakaldın. '
      'Gözlerini açtığında ışıklar sönmüş, ağır meşe kapı çoktan kilitlenmiş. '
      'Kütüphane sorumlusu Nuri Bey yedek anahtarlarını hep bu odada tutardı. '
      'Dört duvarı dikkatle incele ve sabah olmadan çıkış yolunu bul.';

  /// Görme engelli modda açılışta okunur: hikaye + kontroller.
  static const String storyIntroBlind =
      'Eski şehir kütüphanesinde ders çalışırken uyuyakaldın. '
      'Gözlerini açtığında ışıklar sönmüş, ağır meşe kapı çoktan kilitlenmiş. '
      'Kütüphane sorumlusu Nuri Bey yedek anahtarlarını hep bu odada tutardı. '
      'Kontroller şöyle. '
      'Duvarlar ya da nesneler arasında gezmek için sağa veya sola kaydır. '
      'Bulunduğun yeri dinlemek için tek tıkla. '
      'Yaklaşmak ya da bir şeyle etkileşime girmek için çift tıkla. '
      'Geri çıkmak için aşağı kaydır. '
      'Cebindeki eşyalardan birini seçmek için yukarı kaydır. '
      'Takılırsan ekrana uzun bas, sana bir ipucu fısıldanacak. '
      'Şu an Masa Duvarı önündesin.';

  static const String victoryText =
      'İri demir anahtar kilitte ağır ağır döndü ve meşe kapı uzun bir gıcırtıyla açıldı. '
      'Serin gece havası yüzüne çarptı. '
      'Nuri Bey\'in sakladığı her sırrı çözdün ve gece yarısı kütüphanesinden kaçmayı başardın. '
      'Tebrikler, özgürsün!';

  // ---------------------------------------------------------------------------
  // Mektup (masadaki kapanış notu)
  // Cevabı açıkça söylemez; "ışığın gölgesi" ve "fitil" lambaya doğal bir ima.
  // ---------------------------------------------------------------------------
  static const String letterTitle = 'Kapanış Notu';

  static const String letterBody =
      'Okuma salonu bu akşam da geç boşaldı. İade edilen kitapları sabah ilk iş '
      'raflarına dizelim.\n\n'
      'Kuruluş kayıtları yine camlı dolapta; kapağı kilitli kalsın, tozlanmasınlar. '
      'Dolabın küçük anahtarı her zamanki yerinde, gece boyu ışığın gölgesinde '
      'beklesin.\n\n'
      'Lambanın fitili iyice kısaldı, yarın yenisini alalım.\n\n'
      '— Kütüphane Sorumlusu Nuri';

  /// Görme engelli modda okunacak hali (satır sonları ve uzun çizgi olmadan).
  static const String letterBodyBlind =
      'Okuma salonu bu akşam da geç boşaldı. İade edilen kitapları sabah ilk iş '
      'raflarına dizelim. '
      'Kuruluş kayıtları yine camlı dolapta; kapağı kilitli kalsın, tozlanmasınlar. '
      'Dolabın küçük anahtarı her zamanki yerinde, gece boyu ışığın gölgesinde '
      'beklesin. '
      'Lambanın fitili iyice kısaldı, yarın yenisini alalım. '
      'İmza: Kütüphane Sorumlusu Nuri.';

  // ---------------------------------------------------------------------------
  // Kitap (dolaptaki kuruluş kaydı)
  // bookBody yalnızca kitabın kendi metni; kenar notu ayrı (bookMarginNote).
  // ---------------------------------------------------------------------------
  static const String bookTitle = 'Kütüphane Kuruluş Kaydı';

  static const String bookBody =
      'Kayıt No: IV\n\n'
      'Şehrin ilk halk kütüphanesi, ağır meşe kapılarını 1894 yılının soğuk bir '
      'kış gecesinde okuyucularına açtı. O ilk gece raflarda yalnızca kırk iki '
      'kitap, masada da tek bir gaz lambası vardı.\n\n'
      'Kurucular, kütüphanenin en kıymetli emanetlerini kimsenin aklına '
      'gelmeyecek bir yerde saklamaya karar verdiler.';

  /// Kitap sayfasının alt köşesine eğik, soluk kurşun kalemle basılacak not.
  static const String bookMarginNote = 'Sırlarım, doğduğum yılda kilitli. — N.';

  /// Görme engelli modda okunacak hali. 1894 düz yıl olarak okunur.
  static const String bookBodyBlind =
      'Kayıt numarası dört. '
      'Şehrin ilk halk kütüphanesi, ağır meşe kapılarını 1894 yılının soğuk bir '
      'kış gecesinde okuyucularına açtı. O ilk gece raflarda yalnızca kırk iki '
      'kitap, masada da tek bir gaz lambası vardı. '
      'Kurucular, kütüphanenin en kıymetli emanetlerini kimsenin aklına '
      'gelmeyecek bir yerde saklamaya karar verdiler. '
      'Sayfanın alt köşesine kurşun kalemle eğik bir not düşülmüş: '
      'Sırlarım, doğduğum yılda kilitli.';

  // ---------------------------------------------------------------------------
  // Etkileşim geri bildirimleri (kısa metinler)
  // ...Visual: standart mod durum çubuğu, ...Blind: görme engelli mod seslendirmesi
  // ---------------------------------------------------------------------------
  static const String fbLampLiftedVisual =
      'Gaz lambasını kenara çektin. Altında küçük bir şey parlıyor!';
  static const String fbLampLiftedBlind =
      'Gaz lambasını kenara çektin. Altında küçük bir şey parlıyor. '
      'Sağa veya sola kaydırıp yeni öğeyi bulabilirsin.';
  static const String fbLampAlreadyLifted =
      'Sönmüş eski bir gaz lambası, zaten kenara çekilmiş.';
  static const String fbLampIdle = 'Sönmüş eski bir gaz lambası. Camı soğuk.';

  static const String fbBrassKeyTakenVisual =
      'Küçük Pirinç Anahtar cebine eklendi.';
  static const String fbBrassKeyTakenBlind =
      'Küçük Pirinç Anahtar cebine eklendi. '
      'Cebindeki eşyaları seçmek için yukarı kaydırabilirsin.';

  static const String fbCabinetUnlockedVisual =
      'Pirinç anahtar kilide oturdu, dolabın cam kapağı aralandı.';
  static const String fbCabinetUnlockedBlind =
      'Pirinç anahtar kilide oturdu ve dolabın cam kapağı aralandı. '
      'İçeride eski, deri ciltli bir kitap dikkatini çekiyor. İncelemek için çift tıkla.';
  static const String fbCabinetLocked =
      'Camlı dolap kilitli. Zarif ve küçük bir anahtar gerekiyor.';
  static const String fbCabinetLockedVisualHint =
      'Camlı dolap kilitli. Alttaki envanterden bir eşya seçip yeniden dene.';
  static const String fbCabinetLockedBlindHint =
      'Camlı dolap kilitli. Elini cebine attın. '
      'Cebindeki eşyayı seçmek için yukarı kaydırıp tekrar çift tıkla.';
  static const String fbWrongItemSmallLock =
      'Elindeki eşya bu küçük kilide uymuyor.';

  static const String fbPaintingOpenedVisual =
      'Tablo menteşesinden yana açıldı! Arkasında gizli bir çelik kasa var.';
  static const String fbPaintingOpenedBlind =
      'Tablo menteşesinden yana açıldı. Arkasında duvara gömülü, '
      'dört haneli şifre kilidi olan çelik bir kasa var. Şifreyi girmek için çift tıkla.';

  static const String fbSafeOpenedVisual =
      'Kasa açıldı! İçinde iri bir demir anahtar duruyor.';
  static const String fbSafeOpenedBlind =
      'Son rakam da yerine oturdu ve çelik kasa açıldı. '
      'İçinde iri ve soğuk bir demir anahtar duruyor.';
  static const String fbSafeWrongCode = 'Şifre yanlış, tekrar dene.';
  static const String fbSafeExited =
      'Şifre ekranından çıkıldı. Çelik kasanın önündesin.';

  static const String fbIronKeyTakenVisual =
      'Büyük Demir Anahtar cebine eklendi.';
  static const String fbIronKeyTakenBlind =
      'Büyük Demir Anahtar cebine eklendi. '
      'Kasada başka bir şey kalmadı, oda görünümüne döndün.';

  static const String fbDoorLocked =
      'Ağır meşe kapı kilitli. Büyük bir anahtar gerekiyor.';
  static const String fbDoorLockedVisualHint =
      'Ağır meşe kapı kilitli. Alttaki envanterden bir eşya seçip yeniden dene.';
  static const String fbDoorLockedBlindHint =
      'Ağır meşe kapı kilitli. Elini cebine attın. '
      'Cebindeki eşyayı seçmek için yukarı kaydırıp tekrar çift tıkla.';
  static const String fbWrongItemDoor =
      'Elindeki eşya bu ağır kilide uymuyor. Bu kilit küçük bir anahtarla açılacak türden değil.';

  static const String fbPocketEmpty = 'Cebin şu an boş.';
  static const String fbNothingLeft = 'Bu duvarda inceleyecek başka bir şey kalmadı.';
  static const String fbHintLoading = 'İpucu hazırlanıyor, lütfen bekle.';

  // ---------------------------------------------------------------------------
  // Envanter eşyaları
  // ---------------------------------------------------------------------------
  static const List<V2Item> items = [
    V2Item(
      id: itemBrassKey,
      name: 'Küçük Pirinç Anahtar',
      description:
          'Başına minik bir kitap işareti oyulmuş, zarif ve küçük bir pirinç anahtar.',
      iconPath: iconBrassKeyPath,
    ),
    V2Item(
      id: itemIronKey,
      name: 'Büyük Demir Anahtar',
      description:
          'Avucunu dolduran, ağır ve soğuk bir demir anahtar. Odadaki küçük kilitlere fazla büyük.',
      iconPath: iconIronKeyPath,
    ),
  ];

  static V2Item? getItemById(String id) {
    for (final item in items) {
      if (item.id == id) return item;
    }
    return null;
  }

  // ---------------------------------------------------------------------------
  // Hotspotlar (yakın çekim alt nesneleri)
  // ---------------------------------------------------------------------------
  static const V2Hotspot hsLetter = V2Hotspot(
    id: 'hs_letter',
    name: 'Kapanış Notu',
    blindDescription:
        'Masanın kenarında katlanmış, sararmış bir not duruyor. Okumak için çift tıkla.',
    x: 0.30,
    y: 0.54,
    width: 0.58,
    height: 0.22,
  );

  static const V2Hotspot hsLamp = V2Hotspot(
    id: 'hs_lamp',
    name: 'Gaz Lambası',
    blindDescription:
        'Masanın üzerinde sönmüş, ağır camlı pirinç bir gaz lambası duruyor.',
    x: 0.06,
    y: 0.08,
    width: 0.26,
    height: 0.58,
  );

  static const V2Hotspot hsBrassKey = V2Hotspot(
    id: 'hs_brass_key',
    name: 'Küçük Pirinç Anahtar',
    blindDescription:
        'Lambanın durduğu yerde küçük, pirinç bir anahtar parlıyor. Almak için çift tıkla.',
    x: 0.10,
    y: 0.58,
    width: 0.20,
    height: 0.10,
  );

  static const V2Hotspot hsCabinetLock = V2Hotspot(
    id: 'hs_cabinet_lock',
    name: 'Pirinç Kilit',
    blindDescription:
        'Kitap dolabının cam kapağında küçük, pirinç bir kilit var.',
    x: 0.38,
    y: 0.43,
    width: 0.24,
    height: 0.17,
  );

  static const V2Hotspot hsBook = V2Hotspot(
    id: 'hs_book',
    name: 'Eski Deri Kitap',
    blindDescription:
        'Açılan rafın önünde sırtı yaldızlı, eski bir deri kitap duruyor. Okumak için çift tıkla.',
    x: 0.37,
    y: 0.37,
    width: 0.26,
    height: 0.21,
  );

  static const V2Hotspot hsPainting = V2Hotspot(
    id: 'hs_painting',
    name: 'Yaldızlı Tablo',
    blindDescription:
        'Yaldız çerçeveli büyük bir tablo. Bir kenarı duvardan hafifçe ayrılmış gibi duruyor.',
    x: 0.21,
    y: 0.23,
    width: 0.58,
    height: 0.42,
  );

  static const V2Hotspot hsSafeDial = V2Hotspot(
    id: 'hs_safe_dial',
    name: 'Çelik Kasa',
    blindDescription:
        'Tablonun arkasında, dört haneli şifre kilidi olan çelik bir kasa var. Şifre girmek için çift tıkla.',
    x: 0.25,
    y: 0.26,
    width: 0.47,
    height: 0.38,
  );

  static const V2Hotspot hsIronKey = V2Hotspot(
    id: 'hs_iron_key',
    name: 'Büyük Demir Anahtar',
    blindDescription:
        'Açık kasanın içinde iri ve ağır bir demir anahtar duruyor. Almak için çift tıkla.',
    x: 0.32,
    y: 0.41,
    width: 0.30,
    height: 0.14,
  );

  static const V2Hotspot hsDoorLock = V2Hotspot(
    id: 'hs_door_lock',
    name: 'Demir Kapı Kilidi',
    blindDescription:
        'Ağır meşe kapının ortasında kocaman, demir bir kilit var.',
    x: 0.24,
    y: 0.29,
    width: 0.62,
    height: 0.42,
  );

  // ---------------------------------------------------------------------------
  // Duvarlar (sırayla)
  // ---------------------------------------------------------------------------
  static const List<V2Wall> walls = [
    V2Wall(
      id: wallDesk,
      name: 'Masa Duvarı',
      wallImagePath: wallDeskImage,
      fallbackImagePath: 'assets/images/item_1.png',
      blindWallDescription:
          'Önünde tozlu, ahşap bir çalışma masası duruyor. '
          'Üstünde sönmüş bir gaz lambası ve katlanmış bir not var.',
      hotspots: [hsLetter, hsLamp, hsBrassKey],
    ),
    V2Wall(
      id: wallCabinet,
      name: 'Dolap Duvarı',
      wallImagePath: wallCabinetImage,
      fallbackImagePath: 'assets/images/item_2.png',
      blindWallDescription:
          'Önünde camlı, uzun bir kitap dolabı yükseliyor. '
          'Camın ardında solmuş ciltler sıralanmış, kapağı kilitli.',
      hotspots: [hsCabinetLock, hsBook],
    ),
    V2Wall(
      id: wallPainting,
      name: 'Tablo Duvarı',
      wallImagePath: wallPaintingImage,
      fallbackImagePath: 'assets/images/item_3.png',
      blindWallDescription:
          'Duvarda yaldız çerçeveli, gizemli ve eski bir tablo asılı. '
          'Bir kenarı duvardan hafifçe ayrılmış gibi duruyor.',
      hotspots: [hsPainting, hsSafeDial, hsIronKey],
    ),
    V2Wall(
      id: wallDoor,
      name: 'Kapı Duvarı',
      wallImagePath: wallDoorImage,
      fallbackImagePath: 'assets/images/item_4.png',
      blindWallDescription:
          'Odanın en karanlık köşesinde demir kuşaklı, ağır bir meşe kapı duruyor. '
          'Üzerinde kocaman bir demir kilit var.',
      hotspots: [hsDoorLock],
    ),
  ];

  static V2Wall? getWallById(String id) {
    for (final wall in walls) {
      if (wall.id == id) return wall;
    }
    return null;
  }

  // ---------------------------------------------------------------------------
  // Duruma göre yardımcılar (V2TempData ile aynı imzalar)
  // ---------------------------------------------------------------------------
  static String getWallBlindDescription(String wallId, Set<String> flags) {
    switch (wallId) {
      case wallDesk:
        if (flags.contains(flagLampLifted) && !flags.contains(flagBrassKeyTaken)) {
          return 'Önünde tozlu çalışma masası duruyor. Gaz lambası kenara çekilmiş '
              've altında küçük bir şey parlıyor.';
        }
        if (flags.contains(flagBrassKeyTaken)) {
          return 'Önünde tozlu çalışma masası duruyor. Üstünde kenara çekilmiş '
              'sönük gaz lambası ve Nuri Bey\'in kapanış notu var.';
        }
        return getWallById(wallDesk)!.blindWallDescription;
      case wallCabinet:
        if (flags.contains(flagCabinetUnlocked)) {
          return 'Önünde camlı kitap dolabı duruyor. Kapağı açık, rafların önünde '
              'eski, deri ciltli bir kitap dikkat çekiyor.';
        }
        return getWallById(wallCabinet)!.blindWallDescription;
      case wallPainting:
        if (flags.contains(flagIronKeyTaken)) {
          return 'Yaldızlı tablo yana açılmış, arkasındaki çelik kasa açık ve boş.';
        }
        if (flags.contains(flagSafeUnlocked)) {
          return 'Yaldızlı tablo yana açılmış, arkasındaki çelik kasa açık duruyor.';
        }
        if (flags.contains(flagPaintingOpened)) {
          return 'Yaldızlı tablo yana açılmış, arkasında şifreli bir çelik kasa var.';
        }
        return getWallById(wallPainting)!.blindWallDescription;
      case wallDoor:
        if (flags.contains(flagDoorUnlocked)) {
          return 'Ağır meşe kapı ardına kadar açık.';
        }
        return getWallById(wallDoor)!.blindWallDescription;
      default:
        return '';
    }
  }

  static String getCloseupImagePath(String wallId, Set<String> flags) {
    switch (wallId) {
      case wallDesk:
        if (flags.contains(flagBrassKeyTaken)) return deskLampEmptyImage;
        if (flags.contains(flagLampLifted)) return deskLampLiftedImage;
        return deskCloseupImage;
      case wallCabinet:
        if (flags.contains(flagCabinetUnlocked)) return cabinetOpenCloseupImage;
        return cabinetClosedCloseupImage;
      case wallPainting:
        if (flags.contains(flagIronKeyTaken)) return paintingSafeEmptyImage;
        if (flags.contains(flagSafeUnlocked)) return paintingSafeOpenImage;
        if (flags.contains(flagPaintingOpened)) return paintingSafeClosedImage;
        return wallPaintingImage;
      case wallDoor:
        return doorCloseupImage;
      default:
        return deskCloseupImage;
    }
  }

  static String getCloseupStateLabel(String wallId, Set<String> flags) {
    switch (wallId) {
      case wallDesk:
        if (flags.contains(flagBrassKeyTaken)) return 'Pirinç Anahtar Alındı';
        if (flags.contains(flagLampLifted)) return 'Lamba Kaldırıldı';
        return 'Masa Yakın Çekim';
      case wallCabinet:
        if (flags.contains(flagCabinetUnlocked)) return 'Dolap Açık';
        return 'Dolap Kilitli';
      case wallPainting:
        if (flags.contains(flagIronKeyTaken)) return 'Kasa Boş';
        if (flags.contains(flagSafeUnlocked)) return 'Kasa Açık';
        if (flags.contains(flagPaintingOpened)) return 'Kasa Ortaya Çıktı';
        return 'Tablo Kapalı';
      case wallDoor:
        if (flags.contains(flagDoorUnlocked)) return 'Kapı Açık';
        return 'Kapı Kilitli';
      default:
        return 'Yakın Çekim';
    }
  }

  static List<V2Hotspot> getActiveHotspots(String wallId, Set<String> flags) {
    switch (wallId) {
      case wallDesk:
        return [
          hsLetter,
          hsLamp,
          if (flags.contains(flagLampLifted) && !flags.contains(flagBrassKeyTaken))
            hsBrassKey,
        ];
      case wallCabinet:
        return [
          if (!flags.contains(flagCabinetUnlocked)) hsCabinetLock,
          if (flags.contains(flagCabinetUnlocked)) hsBook,
        ];
      case wallPainting:
        return [
          if (!flags.contains(flagPaintingOpened)) hsPainting,
          if (flags.contains(flagPaintingOpened) && !flags.contains(flagSafeUnlocked))
            hsSafeDial,
          if (flags.contains(flagSafeUnlocked) && !flags.contains(flagIronKeyTaken))
            hsIronKey,
        ];
      case wallDoor:
        return [hsDoorLock];
      default:
        return const [];
    }
  }

  // ---------------------------------------------------------------------------
  // Gemini V2 ipucu bağlamı (yalnızca yapay zekâ için, oyuncuya gösterilmez)
  // ---------------------------------------------------------------------------
  static const String fullScenarioForAI =
      'Oyunun adı Gece Yarısı Kütüphanesi. Oyuncu eski bir şehir kütüphanesinde '
      'uyuyakalmış, gece yarısı uyanmış ve ağır meşe kapı kilitli. Oda dört duvardan '
      'oluşuyor: Masa Duvarı, Dolap Duvarı, Tablo Duvarı ve Kapı Duvarı. Oyuncu '
      'duvarlar arasında dolaşıyor, bir duvara yaklaşınca yakın çekimde alt nesnelerle '
      'etkileşime giriyor ve bulduğu eşyaları cebinde (envanterde) taşıyor. '
      'Çözüm zinciri: '
      '1) Masa Duvarı: Kütüphane sorumlusu Nuri Bey\'in kapanış notu var; notta dolabın '
      'küçük anahtarının gece boyu ışığın gölgesinde beklediği ima ediliyor. '
      '2) Masadaki sönmüş gaz lambası kaldırılınca altında küçük pirinç anahtar görünür, '
      'oyuncu onu cebine alır. '
      '3) Dolap Duvarı: Camlı kitap dolabının küçük pirinç kilidi, cepten pirinç anahtar '
      'seçilip kullanılınca açılır. '
      '4) Dolaptaki eski deri kitap okununca kütüphanenin 1894 yılında açıldığı ve sayfa '
      'kenarındaki "Sırlarım, doğduğum yılda kilitli" notu öğrenilir. '
      '5) Tablo Duvarı: Yaldızlı tablonun bir kenarı duvardan ayrık; tablo yana açılınca '
      'arkasında dört haneli şifreli çelik kasa çıkar. '
      '6) Kasanın şifresi kütüphanenin doğum yılıdır, yani 1894. Kasa açılınca içinde iri '
      'demir anahtar vardır, oyuncu onu cebine alır. '
      '7) Kapı Duvarı: Ağır meşe kapının demir kilidi, cepten büyük demir anahtar seçilip '
      'kullanılınca açılır ve oyun biter. Pirinç anahtar bu kilide uymaz.';

  /// Her bayrağa ulaşmak için gerekenler. Sıradaki eksik bayrağın bağlamı
  /// ipucu isteğine eklenir.
  static const Map<String, String> hintContexts = {
    flagLetterRead:
        'Oyuncu henüz masadaki kapanış notunu okumadı. Not Masa Duvarı yakın '
        'çekimindedir ve lambaya dair doğal bir ima taşır.',
    flagLampLifted:
        'Pirinç anahtar masadaki sönmüş gaz lambasının altında. Oyuncu Masa Duvarı '
        'yakın çekiminde lambayla etkileşime girmeli. Lambayı açıkça söyleme; '
        'masadaki nesneleri tek tek yoklamasını ya da nottaki ışık ve gölge imasını '
        'düşünmesini öner.',
    flagBrassKeyTaken:
        'Lamba kaldırıldı ve altında pirinç anahtar parlıyor. Oyuncu anahtarı alıp '
        'cebine koymalı. Gözünün önündeki parıltıya dikkat çek.',
    flagCabinetUnlocked:
        'Oyuncunun cebinde pirinç anahtar var. Dolap Duvarı\'ndaki camlı dolabın küçük '
        'kilidinde kullanmalı. Hangi kilit olduğunu açıkça söyleme; küçük ve zarif bir '
        'anahtarın odada hangi kilide yakışacağını düşündür.',
    flagBookRead:
        'Dolap açıldı. İçindeki eski deri kitap okunmalı. Açılan dolapta dikkat çeken '
        'bir şey olduğunu ima et.',
    flagPaintingOpened:
        'Kitap okundu. Sıradaki adım Tablo Duvarı\'ndaki yaldızlı tablonun yana '
        'açılması. Tablonun duvardan ayrık duran kenarına ya da kitaptaki "kimsenin '
        'aklına gelmeyecek yer" sözüne dolaylı gönderme yap.',
    flagSafeUnlocked:
        'Tablonun arkasındaki çelik kasa açılmalı. Şifre 1894, kitaptaki kuruluş yılı '
        've kenar notundaki "doğduğum yıl" ile bulunur. Şifreyi, yılı ya da rakamları '
        'ASLA söyleme; okuduğu sayfalarda gözden kaçırdığı bir ayrıntı olabileceğini ima et.',
    flagIronKeyTaken:
        'Kasa açık ve içinde iri demir anahtar var. Oyuncu onu alıp cebine koymalı.',
    flagDoorUnlocked:
        'Oyuncunun cebinde iri demir anahtar var. Kapı Duvarı\'ndaki ağır meşe kapının '
        'demir kilidinde kullanmalı. Ağır bir anahtarın ağır bir kilide yakışacağını ima et.',
  };
}
