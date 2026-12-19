/// Gece Yarısı Kütüphanesi - V2 (4 bölümlü kaçış odası) oyun verileri.
///
/// Ortak sözleşme (ID'ler değişmedi):
/// - Duvarlar: 'wall_desk', 'wall_cabinet', 'wall_painting', 'wall_door'
/// - Eşyalar: 'item_brass_key', 'item_iron_key'
/// - Bayraklar: 'letter_read', 'lamp_lifted', 'brass_key_taken',
///   'cabinet_unlocked', 'book_read', 'painting_opened', 'safe_unlocked',
///   'iron_key_taken', 'door_unlocked'
/// - Hotspotlar: 'hs_letter', 'hs_lamp', 'hs_brass_key', 'hs_cabinet_lock',
///   'hs_book', 'hs_painting', 'hs_safe_dial', 'hs_iron_key', 'hs_door_lock'
///
/// Ekranda görünen adlar: Çalışma Masası, Kitap Dolabı, Yaldızlı Tablo,
/// Çıkış Kapısı.
///
/// Koordinatlar 0.0–1.0 oranıdır (x, y: sol üst köşe; width, height: boyut).
/// Tamamı gerçek 1080x1920 görseller üzerinde ölçülmüş ve kutular görselin
/// üstüne çizilerek kontrol edilmiştir. Her kutu yalnızca ilgili nesneyi
/// kapsar:
/// - Yakın çekim hotspotları ilgili yakın çekim görseline göredir.
/// - V2Wall.wallHotspot, yakınlaştırma öncesi duvar görseline göredir.
/// - Gaz lambası, kaldırılmadan önce masanın önünde, kaldırıldıktan sonra
///   arka rafta durur. Bu yüzden iki kutusu vardır (hsLamp, hsLampLifted);
///   ikisinin id'si de 'hs_lamp' olduğu için ekran kodu değişmeden çalışır.
library;

// --- BÖLÜM: VERİ MODELLERİ (ENVANTER EŞYASI, ORANSAL HITBOX VE DUVAR) ---

/// Envanterde taşınabilen eşya modeli (ör. pirinç anahtar, demir anahtar).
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

/// 9:16 sahne üzerinde 0.0–1.0 arası oransal koordinatlarla tanımlanan etkileşimli nesne kutusu.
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

/// Odanın dört bölümünden her birini temsil eden duvar modeli.
class V2Wall {
  final String id;
  final String name;
  final String wallImagePath;
  final String blindWallDescription;
  final List<V2Hotspot> hotspots;

  /// Yakınlaştırma öncesi duvar görselindeki ana nesnenin kutusu
  /// (masa, dolap, tablo, kapı). Bu alana dokununca yakın çekime girilir.
  final V2Hotspot? wallHotspot;

  /// Ana duvar görseli yüklenemezse gösterilecek yedek görsel yolu.
  final String fallbackImagePath;

  const V2Wall({
    required this.id,
    required this.name,
    required this.wallImagePath,
    required this.blindWallDescription,
    required this.hotspots,
    this.wallHotspot,
    this.fallbackImagePath = 'assets/images/room_bg.png',
  });

  /// Duvar görsel yoluna kısa erişim sağlayan özellik.
  String get v2ImagePath => wallImagePath;

  /// Görme engelli duvar betimlemesine kısa erişim sağlayan özellik.
  String get blindDescription => blindWallDescription;
}

// --- BÖLÜM: OYUN SABİTLERİ, METİNLER, 4 DUVAR HARİTASI VE DURUM YARDIMCILARI ---

/// 4 duvarlı kaçış odası için tüm sabit kimlikleri, ses/görsel yollarını, metinleri ve
/// duruma bağlı yardımcı metodları barındıran merkezi veri sınıfı.
class V2GameData {
  // --- BÖLÜM: SABİT KİMLİKLER (DUVAR, EŞYA, İLERLEME BAYRAKLARI VE KASA ŞİFRESİ) ---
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

  /// Bayrakların oyundaki doğal sırası.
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

  // --- BÖLÜM: SES EFEKTİ VE GÖRSEL VARLIK YOLLARI ---
  // Ses efektleri AudioService.playEffect ile assets/sounds/ altından çalınır.
  static const String sfxTap = 'tap.mp3';
  static const String sfxSuccess = 'success.mp3';
  static const String sfxError = 'error.mp3'; // yanlış şifre
  static const String sfxDoorOpen = 'door_open.mp3'; // çıkış kapısı açılınca
  static const String sfxPaper = 'paper.mp3'; // not ya da kitap açılınca
  static const String sfxPickup = 'pickup.mp3'; // anahtar cebe alınınca
  static const String sfxCreak = 'creak.mp3'; // genel gıcırtı (yedek)
  static const String sfxLamp = 'lamp.mp3'; // gaz lambası kaldırılınca
  static const String sfxCabinetOpen = 'cabinet_open.mp3'; // kitap dolabı açılınca
  static const String sfxPaintingOpen = 'painting_open.mp3'; // tablo yana açılınca
  static const String sfxDialClick = 'dial_click.mp3'; // şifrede her rakam seçiminde
  static const String sfxSafeOpen = 'safe_open.mp3'; // kasa açılınca
  static const String sfxLocked = 'locked.mp3'; // kilitli yere anahtarsız dokununca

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

  // --- BÖLÜM: HİKÂYE, BELGE VE ETKİLEŞİM GERİ BİLDİRİM METİNLERİ ---
  // Açılış, hikâye ve zafer metinleri.
  static const String gameTitle = 'Gece Yarısı Kütüphanesi';

  static const String homeBlindPrompt =
      'Gece Yarısı Kütüphanesi. Görme engelli moduna geçmek için ekrana uzun bas.';

  /// Standart modda açılışta bir kez okunur. Kontrol talimatı içermez.
  static const String storyIntroVisual =
      'Eski şehir kütüphanesinde ders çalışırken uyuyakaldın. '
      'Gözlerini açtığında ışıklar sönmüş, ağır meşe kapı kilitlenmişti. '
      'Kütüphane sorumlusu Nuri Bey, yedek anahtarları her zaman bu odada saklardı. '
      'Odayı dikkatle incele ve sabah olmadan çıkış yolunu bul.';

  /// Görme engelli modda açılışta okunur: hikaye ve kontroller.
  static const String storyIntroBlind =
      'Eski şehir kütüphanesinde ders çalışırken uyuyakaldın. '
      'Gözlerini açtığında ışıklar sönmüş, ağır meşe kapı kilitlenmişti. '
      'Kütüphane sorumlusu Nuri Bey, yedek anahtarları her zaman bu odada saklardı. '
      'Oyunu şöyle oynayacaksın. '
      'Odanın bölümleri ve nesneler arasında gezmek için sağa ya da sola kaydır. '
      'Bulunduğun yeri dinlemek için tek tıkla. '
      'Bir nesneye yaklaşmak ya da onunla etkileşime girmek için çift tıkla. '
      'Geri çıkmak için aşağı kaydır. '
      'Cebindeki eşyalardan birini seçmek için yukarı kaydır. '
      'Takıldığında ekrana uzun bas, sana bir ipucu verilecek. '
      'Şu an Çalışma Masası önündesin.';

  static const String victoryText =
      'İri demir anahtarı kilitte çevirdin ve meşe kapı uzun bir gıcırtıyla açıldı. '
      'Serin gece havası yüzüne çarptı. '
      'Nuri Bey\'in sakladığı bütün sırları çözdün ve kütüphaneden kaçmayı başardın. '
      'Tebrikler, artık özgürsün!';

  // ---------------------------------------------------------------------------
  // Mektup (masadaki kapanış notu)
  // Cevabı açıkça söylemez; "ışığın gölgesi" ve "lambanın fitili" ile lambayı
  // doğal biçimde ima eder.
  // ---------------------------------------------------------------------------
  static const String letterTitle = 'Kapanış Notu';

  static const String letterBody =
      'Okuma salonu bu akşam da geç boşaldı. Sabah ilk iş, iade edilen kitapları '
      'raflarına yerleştirelim.\n\n'
      'Kuruluş kayıtları yine kitap dolabında duruyor. Tozlanmasınlar diye dolabı '
      'kilitledim. Dolabın küçük anahtarını her zamanki yerine, ışığın gölgesine '
      'bıraktım.\n\n'
      'Lambanın fitili iyice kısaldı. Yarın yenisini almayı unutmayalım.\n\n'
      'Kütüphane Sorumlusu\nNuri';

  /// Görme engelli modda okunacak hali.
  static const String letterBodyBlind =
      'Okuma salonu bu akşam da geç boşaldı. Sabah ilk iş, iade edilen kitapları '
      'raflarına yerleştirelim. '
      'Kuruluş kayıtları yine kitap dolabında duruyor. Tozlanmasınlar diye dolabı '
      'kilitledim. Dolabın küçük anahtarını her zamanki yerine, ışığın gölgesine '
      'bıraktım. '
      'Lambanın fitili iyice kısaldı. Yarın yenisini almayı unutmayalım. '
      'İmza: Kütüphane Sorumlusu Nuri.';

  // ---------------------------------------------------------------------------
  // Kitap (kitap dolabındaki kuruluş kaydı)
  // bookBody yalnızca kitabın kendi metnidir; kenar notu ayrıdır (bookMarginNote).
  // ---------------------------------------------------------------------------
  static const String bookTitle = 'Kütüphane Kuruluş Kaydı';

  static const String bookBody =
      'Kayıt No: IV\n\n'
      'Şehrin ilk halk kütüphanesi, 1894 yılının soğuk bir kış gecesinde '
      'kapılarını okuyucularına açtı. O gece raflarda yalnızca kırk iki kitap, '
      'masada ise tek bir gaz lambası vardı.\n\n'
      'Kurucular, kütüphanenin en değerli emanetlerini kimsenin aklına '
      'gelmeyecek bir yerde saklamaya karar verdi.';

  /// Kitap sayfasının alt köşesine eğik, soluk kurşun kalemle basılacak not.
  static const String bookMarginNote = 'Sırlarım, doğduğum yılda kilitli. — N.';

  /// Görme engelli modda okunacak hali. 1894 düz yıl olarak okunur.
  static const String bookBodyBlind =
      'Kayıt numarası dört. '
      'Şehrin ilk halk kütüphanesi, 1894 yılının soğuk bir kış gecesinde '
      'kapılarını okuyucularına açtı. O gece raflarda yalnızca kırk iki kitap, '
      'masada ise tek bir gaz lambası vardı. '
      'Kurucular, kütüphanenin en değerli emanetlerini kimsenin aklına '
      'gelmeyecek bir yerde saklamaya karar verdi. '
      'Sayfanın alt köşesinde kurşun kalemle yazılmış eğik bir not var: '
      'Sırlarım, doğduğum yılda kilitli.';

  // ---------------------------------------------------------------------------
  // Etkileşim geri bildirimleri
  // ...Visual: standart mod durum çubuğu, ...Blind: görme engelli mod seslendirmesi
  // ---------------------------------------------------------------------------
  static const String fbLampLiftedVisual =
      'Gaz lambasını kaldırdın. Altında küçük bir şey parlıyor!';
  static const String fbLampLiftedBlind =
      'Gaz lambasını kaldırdın. Altında küçük bir şey parlıyor. '
      'Yeni öğeyi bulmak için sağa ya da sola kaydır.';
  static const String fbLampAlreadyLifted = 'Gaz lambasını zaten kaldırmıştın.';
  static const String fbLampIdle = 'Eski bir gaz lambası. Sönmüş ve camı soğuk.';

  static const String fbBrassKeyTakenVisual = 'Küçük pirinç anahtarı cebine koydun.';
  static const String fbBrassKeyTakenBlind =
      'Küçük pirinç anahtarı cebine koydun. '
      'Cebindeki eşyaları seçmek için yukarı kaydırabilirsin.';

  static const String fbCabinetUnlockedVisual =
      'Pirinç anahtar kilide oturdu ve kitap dolabının kapağı açıldı.';
  static const String fbCabinetUnlockedBlind =
      'Pirinç anahtar kilide oturdu ve kitap dolabının kapağı açıldı. '
      'Raflarda eski, deri ciltli bir kitap dikkatini çekiyor. '
      'İncelemek için çift tıkla.';
  static const String fbCabinetLocked =
      'Kitap dolabı kilitli. Bu kilit küçük bir anahtar istiyor.';
  static const String fbCabinetLockedVisualHint =
      'Kitap dolabı kilitli. Alttaki envanterden bir eşya seçip tekrar dene.';
  static const String fbCabinetLockedBlindHint =
      'Kitap dolabı kilitli. Elini cebine attın. '
      'Bir eşya seçmek için yukarı kaydır, sonra tekrar çift tıkla.';
  static const String fbWrongItemSmallLock = 'Elindeki eşya bu küçük kilide uymuyor.';

  static const String fbPaintingOpenedVisual =
      'Tablo menteşesinin üzerinde yana açıldı. Arkasında gizli bir çelik kasa var!';
  static const String fbPaintingOpenedBlind =
      'Tablo menteşesinin üzerinde yana açıldı. '
      'Arkasında duvara gömülü bir çelik kasa var. '
      'Kasa, dört haneli bir şifreyle kilitli. '
      'Şifreyi girmek için çift tıkla.';

  static const String fbSafeOpenedVisual =
      'Kasa açıldı! İçinde iri bir demir anahtar duruyor.';
  static const String fbSafeOpenedBlind =
      'Son rakam da yerine oturdu ve çelik kasa açıldı. '
      'İçinde iri ve soğuk bir demir anahtar duruyor.';
  static const String fbSafeWrongCode = 'Şifre yanlış. Tekrar dene.';
  static const String fbSafeExited = 'Şifre ekranından çıktın. Çelik kasanın önündesin.';

  static const String fbIronKeyTakenVisual = 'Büyük demir anahtarı cebine koydun.';
  static const String fbIronKeyTakenBlind =
      'Büyük demir anahtarı cebine koydun. '
      'Kasada başka bir şey kalmadı. Oda görünümüne döndün.';

  static const String fbDoorLocked =
      'Çıkış kapısı kilitli. Bu ağır kilit büyük bir anahtar istiyor.';
  static const String fbDoorLockedVisualHint =
      'Çıkış kapısı kilitli. Alttaki envanterden bir eşya seçip tekrar dene.';
  static const String fbDoorLockedBlindHint =
      'Çıkış kapısı kilitli. Elini cebine attın. '
      'Bir eşya seçmek için yukarı kaydır, sonra tekrar çift tıkla.';
  static const String fbWrongItemDoor =
      'Elindeki eşya bu ağır kilide uymuyor. Bu kilidi küçük bir anahtar açamaz.';

  static const String fbPocketEmpty = 'Cebin şu an boş.';
  static const String fbNothingLeft = 'Burada inceleyecek başka bir şey kalmadı.';
  static const String fbHintLoading = 'İpucu hazırlanıyor, lütfen bekle.';

  // --- BÖLÜM: ENVANTER EŞYALARI VE KİMLİK SORGUSU ---
  static const List<V2Item> items = [
    V2Item(
      id: itemBrassKey,
      name: 'Küçük Pirinç Anahtar',
      description:
          'Küçük ve zarif bir pirinç anahtar. Başına minik bir kitap işareti oyulmuş.',
      iconPath: iconBrassKeyPath,
    ),
    V2Item(
      id: itemIronKey,
      name: 'Büyük Demir Anahtar',
      description:
          'Ağır ve soğuk bir demir anahtar. Odadaki küçük kilitler için fazla büyük.',
      iconPath: iconIronKeyPath,
    ),
  ];

  /// Verilen eşya kimliğine karşılık gelen V2Item modelini döner.
  static V2Item? getItemById(String id) {
    for (final item in items) {
      if (item.id == id) return item;
    }
    return null;
  }

  // --- BÖLÜM: YAKIN ÇEKİM VE DUVAR HITBOX KOORDİNATLARI ---
  // Yakın çekim hotspot koordinatları 0.0–1.0 oranında ilgili yakın çekim görseline göredir.

  /// desk_closeup / desk_lamp_lifted / desk_lamp_empty: mektup kağıdının gövdesi.
  /// Sağdaki mürekkep hokkası ve tüy kalem kutunun dışındadır.
  static const V2Hotspot hsLetter = V2Hotspot(
    id: 'hs_letter',
    name: 'Kapanış Notu',
    blindDescription:
        'Masanın üzerinde katlanmış, sararmış bir not duruyor. Okumak için çift tıkla.',
    x: 0.32,
    y: 0.56,
    width: 0.41,
    height: 0.19,
  );

  /// desk_closeup: lambanın ilk yeri (masanın önü, solda).
  static const V2Hotspot hsLamp = V2Hotspot(
    id: 'hs_lamp',
    name: 'Gaz Lambası',
    blindDescription: 'Masanın üzerinde sönmüş, pirinç bir gaz lambası duruyor.',
    x: 0.10,
    y: 0.21,
    width: 0.20,
    height: 0.45,
  );

  /// desk_lamp_lifted / desk_lamp_empty: lamba arka rafa kaldırılmış hali.
  static const V2Hotspot hsLampLifted = V2Hotspot(
    id: 'hs_lamp',
    name: 'Gaz Lambası',
    blindDescription: 'Gaz lambası kaldırılmış, masanın arka rafında duruyor.',
    x: 0.17,
    y: 0.08,
    width: 0.17,
    height: 0.37,
  );

  /// desk_lamp_lifted: lambanın eski yerindeki halka ve pirinç anahtar.
  static const V2Hotspot hsBrassKey = V2Hotspot(
    id: 'hs_brass_key',
    name: 'Küçük Pirinç Anahtar',
    blindDescription:
        'Lambanın eski yerinde küçük, pirinç bir anahtar parlıyor. Almak için çift tıkla.',
    x: 0.11,
    y: 0.60,
    width: 0.20,
    height: 0.07,
  );

  /// cabinet_closed_closeup: iki kapak arasındaki pirinç kilit plakaları.
  static const V2Hotspot hsCabinetLock = V2Hotspot(
    id: 'hs_cabinet_lock',
    name: 'Dolap Kilidi',
    blindDescription: 'Kitap dolabının kapağında küçük, pirinç bir kilit var.',
    x: 0.42,
    y: 0.45,
    width: 0.16,
    height: 0.13,
  );

  /// cabinet_open_closeup: orta raftaki deri ciltli kitap.
  static const V2Hotspot hsBook = V2Hotspot(
    id: 'hs_book',
    name: 'Eski Deri Kitap',
    blindDescription:
        'Rafta, sırtı yaldızlı eski bir deri kitap duruyor. Okumak için çift tıkla.',
    x: 0.41,
    y: 0.39,
    width: 0.21,
    height: 0.17,
  );

  /// wall_painting (tablo açılmadan önceki yakın çekim): yaldızlı çerçeve.
  static const V2Hotspot hsPainting = V2Hotspot(
    id: 'hs_painting',
    name: 'Yaldızlı Tablo',
    blindDescription:
        'Yaldız çerçeveli büyük bir tablo. Çerçevenin bir kenarı duvardan hafifçe ayrılmış.',
    x: 0.21,
    y: 0.24,
    width: 0.57,
    height: 0.40,
  );

  /// painting_safe_closed: çelik kasanın kapağı.
  static const V2Hotspot hsSafeDial = V2Hotspot(
    id: 'hs_safe_dial',
    name: 'Çelik Kasa',
    blindDescription:
        'Tablonun arkasında, dört haneli bir şifreyle kilitlenmiş çelik bir kasa var. '
        'Şifre girmek için çift tıkla.',
    x: 0.27,
    y: 0.28,
    width: 0.43,
    height: 0.35,
  );

  /// painting_safe_open: kasanın rafındaki demir anahtar.
  static const V2Hotspot hsIronKey = V2Hotspot(
    id: 'hs_iron_key',
    name: 'Büyük Demir Anahtar',
    blindDescription:
        'Açık kasanın içinde iri ve ağır bir demir anahtar duruyor. Almak için çift tıkla.',
    x: 0.35,
    y: 0.44,
    width: 0.23,
    height: 0.09,
  );

  /// door_closeup: kilit plakası, anahtar deliği ve halka.
  static const V2Hotspot hsDoorLock = V2Hotspot(
    id: 'hs_door_lock',
    name: 'Kapı Kilidi',
    blindDescription: 'Meşe kapının ortasında kocaman, demir bir kilit var.',
    x: 0.24,
    y: 0.28,
    width: 0.66,
    height: 0.42,
  );

  // ---------------------------------------------------------------------------
  // Yakınlaştırma öncesi duvar hotspotları (koordinatlar duvar görsellerine göre)
  // ---------------------------------------------------------------------------
  static const V2Hotspot hsWallDesk = V2Hotspot(
    id: 'hs_wall_desk',
    name: 'Çalışma Masası',
    blindDescription: 'Tozlu, ahşap bir çalışma masası. Yaklaşmak için çift tıkla.',
    x: 0.08,
    y: 0.42,
    width: 0.84,
    height: 0.46,
  );

  static const V2Hotspot hsWallCabinet = V2Hotspot(
    id: 'hs_wall_cabinet',
    name: 'Kitap Dolabı',
    blindDescription: 'Uzun bir kitap dolabı. Yaklaşmak için çift tıkla.',
    x: 0.17,
    y: 0.22,
    width: 0.64,
    height: 0.66,
  );

  static const V2Hotspot hsWallPainting = V2Hotspot(
    id: 'hs_wall_painting',
    name: 'Yaldızlı Tablo',
    blindDescription: 'Yaldız çerçeveli eski bir tablo. Yaklaşmak için çift tıkla.',
    x: 0.21,
    y: 0.24,
    width: 0.57,
    height: 0.40,
  );

  static const V2Hotspot hsWallDoor = V2Hotspot(
    id: 'hs_wall_door',
    name: 'Çıkış Kapısı',
    blindDescription: 'Demir kuşaklı, ağır bir meşe kapı. Yaklaşmak için çift tıkla.',
    x: 0.20,
    y: 0.22,
    width: 0.60,
    height: 0.64,
  );

  // --- BÖLÜM: 4 DUVAR HARİTASI VE DURUMA BAĞLI YARDIMCI METODLAR ---
  // Odanın 4 bölümü 360 derece dönüş sırasına göre listelenir.
  static const List<V2Wall> walls = [
    V2Wall(
      id: wallDesk,
      name: 'Çalışma Masası',
      wallImagePath: wallDeskImage,
      fallbackImagePath: 'assets/images/item_1.png',
      blindWallDescription:
          'Önünde tozlu, ahşap bir çalışma masası var. '
          'Masanın üzerinde sönmüş bir gaz lambası ve katlanmış bir not duruyor.',
      hotspots: [hsLetter, hsLamp, hsBrassKey],
      wallHotspot: hsWallDesk,
    ),
    V2Wall(
      id: wallCabinet,
      name: 'Kitap Dolabı',
      wallImagePath: wallCabinetImage,
      fallbackImagePath: 'assets/images/item_2.png',
      blindWallDescription:
          'Önünde uzun bir kitap dolabı var. '
          'Cam kapaklarının ardında eski kitaplar sıralanmış. Dolabın kapağı kilitli.',
      hotspots: [hsCabinetLock, hsBook],
      wallHotspot: hsWallCabinet,
    ),
    V2Wall(
      id: wallPainting,
      name: 'Yaldızlı Tablo',
      wallImagePath: wallPaintingImage,
      fallbackImagePath: 'assets/images/item_3.png',
      blindWallDescription:
          'Duvarda yaldız çerçeveli, eski ve gizemli bir tablo asılı. '
          'Çerçevenin bir kenarı duvardan hafifçe ayrılmış.',
      hotspots: [hsPainting, hsSafeDial, hsIronKey],
      wallHotspot: hsWallPainting,
    ),
    V2Wall(
      id: wallDoor,
      name: 'Çıkış Kapısı',
      wallImagePath: wallDoorImage,
      fallbackImagePath: 'assets/images/item_4.png',
      blindWallDescription:
          'Odanın en karanlık köşesinde, demir kuşaklı ağır bir meşe kapı var. '
          'Kapının üzerinde kocaman bir demir kilit duruyor.',
      hotspots: [hsDoorLock],
      wallHotspot: hsWallDoor,
    ),
  ];

  /// Verilen duvar kimliğine ait V2Wall tanımını döner.
  static V2Wall? getWallById(String id) {
    for (final wall in walls) {
      if (wall.id == id) return wall;
    }
    return null;
  }

  /// Yakınlaştırma öncesi duvar görünümündeki ana nesne kutusu.
  static V2Hotspot? getWallHotspot(String wallId) => getWallById(wallId)?.wallHotspot;

  /// Aktif bayraklara göre görme engelli modda okunacak güncel duvar betimlemesini döner.
  static String getWallBlindDescription(String wallId, Set<String> flags) {
    switch (wallId) {
      case wallDesk:
        if (flags.contains(flagLampLifted) && !flags.contains(flagBrassKeyTaken)) {
          return 'Önünde tozlu bir çalışma masası var. '
              'Gaz lambası kaldırılmış ve eski yerinde küçük bir şey parlıyor.';
        }
        if (flags.contains(flagBrassKeyTaken)) {
          return 'Önünde tozlu bir çalışma masası var. '
              'Masada kaldırılmış gaz lambası ve Nuri Bey\'in kapanış notu duruyor.';
        }
        return getWallById(wallDesk)!.blindWallDescription;
      case wallCabinet:
        if (flags.contains(flagCabinetUnlocked)) {
          return 'Önünde kitap dolabı var. '
              'Kapağı açık ve raflarda eski, deri ciltli bir kitap dikkat çekiyor.';
        }
        return getWallById(wallCabinet)!.blindWallDescription;
      case wallPainting:
        if (flags.contains(flagIronKeyTaken)) {
          return 'Yaldızlı tablo yana açılmış. Arkasındaki çelik kasa açık ve boş.';
        }
        if (flags.contains(flagSafeUnlocked)) {
          return 'Yaldızlı tablo yana açılmış. Arkasındaki çelik kasa açık duruyor.';
        }
        if (flags.contains(flagPaintingOpened)) {
          return 'Yaldızlı tablo yana açılmış. Arkasında şifreli bir çelik kasa var.';
        }
        return getWallById(wallPainting)!.blindWallDescription;
      case wallDoor:
        if (flags.contains(flagDoorUnlocked)) {
          return 'Çıkış kapısı ardına kadar açık.';
        }
        return getWallById(wallDoor)!.blindWallDescription;
      default:
        return '';
    }
  }

  /// Mevcut ilerleme bayraklarına göre duvarın güncel yakın çekim görsel yolunu döner.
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

  /// Yedek önizleme ekranlarında gösterilecek kısa yakın çekim durum etiketini döner.
  static String getCloseupStateLabel(String wallId, Set<String> flags) {
    switch (wallId) {
      case wallDesk:
        if (flags.contains(flagBrassKeyTaken)) return 'Pirinç Anahtar Alındı';
        if (flags.contains(flagLampLifted)) return 'Lamba Kaldırıldı';
        return 'Çalışma Masası';
      case wallCabinet:
        if (flags.contains(flagCabinetUnlocked)) return 'Kitap Dolabı Açık';
        return 'Kitap Dolabı Kilitli';
      case wallPainting:
        if (flags.contains(flagIronKeyTaken)) return 'Kasa Boş';
        if (flags.contains(flagSafeUnlocked)) return 'Kasa Açık';
        if (flags.contains(flagPaintingOpened)) return 'Kasa Ortaya Çıktı';
        return 'Yaldızlı Tablo';
      case wallDoor:
        if (flags.contains(flagDoorUnlocked)) return 'Kapı Açık';
        return 'Kapı Kilitli';
      default:
        return 'Yakın Çekim';
    }
  }

  /// Mevcut ilerleme bayraklarına göre duvarda etkileşime açık olan alt nesne kutularını döner.
  static List<V2Hotspot> getActiveHotspots(String wallId, Set<String> flags) {
    switch (wallId) {
      case wallDesk:
        final bool lampLifted = flags.contains(flagLampLifted);
        return [
          hsLetter,
          lampLifted ? hsLampLifted : hsLamp,
          if (lampLifted && !flags.contains(flagBrassKeyTaken)) hsBrassKey,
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

  // --- BÖLÜM: YAPAY ZEKÂ İPUCU SENARYO BAĞLAMI ---
  // Yalnızca GeminiService tarafından kullanılır, oyuncuya doğrudan gösterilmez.
  static const String fullScenarioForAI =
      'Oyunun adı Gece Yarısı Kütüphanesi. Oyuncu eski bir şehir kütüphanesinde '
      'uyuyakalmış, gece yarısı uyanmış ve ağır meşe kapı kilitli. Oda dört bölümden '
      'oluşuyor: Çalışma Masası, Kitap Dolabı, Yaldızlı Tablo ve Çıkış Kapısı. '
      'Oyuncu bu bölümler arasında dolaşıyor. Bir bölüme yaklaşınca yakın çekimde '
      'nesnelerle etkileşime giriyor ve bulduğu eşyaları cebinde (envanterde) taşıyor. '
      'Çözüm zinciri: '
      '1) Çalışma Masası: Kütüphane sorumlusu Nuri Bey\'in kapanış notu var. Notta, '
      'kitap dolabının küçük anahtarının ışığın gölgesine bırakıldığı ima ediliyor. '
      '2) Masadaki sönmüş gaz lambası kaldırılınca altında küçük pirinç anahtar görünür. '
      'Oyuncu anahtarı cebine alır. '
      '3) Kitap Dolabı: Dolabın küçük pirinç kilidi, cepten pirinç anahtar seçilip '
      'kullanılınca açılır. '
      '4) Dolaptaki eski deri kitap okununca kütüphanenin 1894 yılında açıldığı öğrenilir. '
      'Sayfa kenarında "Sırlarım, doğduğum yılda kilitli" notu vardır. '
      '5) Yaldızlı Tablo: Tablonun bir kenarı duvardan ayrık durur. Tablo yana açılınca '
      'arkasında dört haneli şifreli bir çelik kasa çıkar. '
      '6) Kasanın şifresi kütüphanenin doğum yılıdır, yani 1894. Kasa açılınca içinde '
      'iri bir demir anahtar vardır. Oyuncu anahtarı cebine alır. '
      '7) Çıkış Kapısı: Ağır meşe kapının demir kilidi, cepten büyük demir anahtar '
      'seçilip kullanılınca açılır ve oyun biter. Pirinç anahtar bu kilide uymaz.';

  /// Her bayrağa ulaşmak için gerekenler (ipucu sistemi için gizli bağlam).
  static const Map<String, String> hintContexts = {
    flagLetterRead:
        'Oyuncu henüz masadaki kapanış notunu okumadı. Not, Çalışma Masası yakın '
        'çekimindedir ve lambaya dair doğal bir ima taşır.',
    flagLampLifted:
        'Pirinç anahtar, masadaki sönmüş gaz lambasının altında. Oyuncu Çalışma Masası '
        'yakın çekiminde lambayla etkileşime girmeli. Lambayı açıkça söyleme. Masadaki '
        'nesneleri tek tek yoklamasını ya da nottaki ışık ve gölge imasını düşünmesini öner.',
    flagBrassKeyTaken:
        'Lamba kaldırıldı ve altında pirinç anahtar parlıyor. Oyuncu anahtarı alıp '
        'cebine koymalı. Gözünün önündeki parıltıya dikkat çek.',
    flagCabinetUnlocked:
        'Oyuncunun cebinde pirinç anahtar var. Anahtarı kitap dolabının küçük kilidinde '
        'kullanmalı. Hangi kilit olduğunu açıkça söyleme. Küçük ve zarif bir anahtarın '
        'odadaki hangi kilide yakışacağını düşündür.',
    flagBookRead:
        'Kitap dolabı açıldı. İçindeki eski deri kitap okunmalı. Açılan dolapta dikkat '
        'çeken bir şey olduğunu ima et.',
    flagPaintingOpened:
        'Kitap okundu. Sıradaki adım, yaldızlı tablonun yana açılması. Tablonun duvardan '
        'ayrık duran kenarına ya da kitaptaki "kimsenin aklına gelmeyecek yer" sözüne '
        'dolaylı gönderme yap.',
    flagSafeUnlocked:
        'Tablonun arkasındaki çelik kasa açılmalı. Şifre 1894; kitaptaki kuruluş yılı ve '
        'kenar notundaki "doğduğum yıl" ile bulunur. Şifreyi, yılı ya da rakamları ASLA '
        'söyleme. Okuduğu sayfalarda gözden kaçırdığı bir ayrıntı olabileceğini ima et.',
    flagIronKeyTaken:
        'Kasa açık ve içinde iri demir anahtar var. Oyuncu anahtarı alıp cebine koymalı.',
    flagDoorUnlocked:
        'Oyuncunun cebinde iri demir anahtar var. Anahtarı çıkış kapısının demir '
        'kilidinde kullanmalı. Ağır bir anahtarın ağır bir kilide yakışacağını ima et.',
  };
}
