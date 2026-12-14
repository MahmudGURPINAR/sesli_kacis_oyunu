/// V2 geçici oda ve hotspot sözleşmesi.
/// Takım arkadaşının hazırladığı v2_game_data.dart merge edildiğinde
/// bu dosya kaldırılıp gerçek V2GameData bağlanacaktır.
class V2WallModel {
  final String id;
  final String name;
  final String v2ImagePath;
  final String fallbackImagePath;
  final String blindDescription;

  const V2WallModel({
    required this.id,
    required this.name,
    required this.v2ImagePath,
    required this.fallbackImagePath,
    required this.blindDescription,
  });
}

class V2HotspotModel {
  final String id;
  final String name;
  final String blindDescription;
  final double x;
  final double y;
  final double width;
  final double height;

  const V2HotspotModel({
    required this.id,
    required this.name,
    required this.blindDescription,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });
}

class V2ItemModel {
  final String id;
  final String name;
  final String description;
  final String iconPath;

  const V2ItemModel({
    required this.id,
    required this.name,
    required this.description,
    required this.iconPath,
  });
}

class V2TempData {
  static const String safePasscode = '1894';

  static const String paperLetterBgPath = 'assets/images/v2/paper_letter_bg.png';
  static const String paperBookBgPath = 'assets/images/v2/paper_book_bg.png';

  static const String letterTitle = 'Kapanış Notu';
  static const String letterBody =
      'Gece kapanışı gecikti, rafları yarın sabah toparlarız. Dolabın küçük '
      'anahtarını yine masada bıraktım; gece karanlığında kaybolmasın diye '
      'hep ışığın yanında tutuyorum. Sabah ilk iş yerine kaldırılacak.\n\n'
      '— Kütüphane Sorumlusu Nuri';

  static const String bookTitle = 'Kütüphane Kuruluş Kaydı';
  static const String bookBody =
      'Kayıt No: IV\n\n'
      'Bu kütüphanenin ağır meşe kapıları ilk kez 1894 yılının soğuk bir kış '
      'gecesinde aralandı. O geceden beri bu duvarlar nice sır sakladı.';

  static const String bookMarginNote =
      'En değerli sırlarım, her şeyin başladığı o yılda kilitli.';

  static const String bookBodyBlind =
      'Kayıt numarası dört. Bu kütüphanenin ağır meşe kapıları ilk kez bir, '
      'sekiz, dokuz, dört yılının soğuk bir kış gecesinde aralandı. '
      'Sayfanın alt kenarına kurşun kalemle şu not düşülmüş: '
      'En değerli sırlarım, her şeyin başladığı o yılda kilitli.';

  static const List<V2ItemModel> items = [
    V2ItemModel(
      id: 'item_brass_key',
      name: 'Küçük Pirinç Anahtar',
      description:
          'Üzerinde zarif bir kitap işlemesi bulunan küçük pirinç anahtar.',
      iconPath: 'assets/images/v2/icon_brass_key.png',
    ),
    V2ItemModel(
      id: 'item_iron_key',
      name: 'Büyük Demir Anahtar',
      description: 'Ağır, eski ve büyük bir demir anahtar.',
      iconPath: 'assets/images/v2/icon_iron_key.png',
    ),
  ];

  static V2ItemModel? getItemById(String id) {
    for (final item in items) {
      if (item.id == id) return item;
    }
    return null;
  }

  static const String storyIntroVisual =
      'Gece yarısı kütüphanesinde gözlerini açtın. Ağır meşe kapı kilitli. '
      'Çıkış yolunu bulmak için odanın dört duvarını dikkatlice incele.';

  static const String storyIntroBlind =
      'Gece yarısı kütüphanesinde gözlerini açtın. Ağır meşe kapı kilitli. '
      'Duvarlar veya nesneler arasında gezmek için sağa sola kaydır, '
      'dinlemek için tek tıkla, yaklaşmak veya etkileşime girmek için çift tıkla. '
      'Geri çıkmak için aşağı kaydır, cebindeki eşyaları seçmek için yukarı kaydır, '
      'ipucu için uzun bas. Şu an Masa Duvarı önündesin.';

  static const List<V2WallModel> walls = [
    V2WallModel(
      id: 'wall_desk',
      name: 'Masa Duvarı',
      v2ImagePath: 'assets/images/v2/wall_desk.png',
      fallbackImagePath: 'assets/images/item_1.png',
      blindDescription:
          'Önünde tozlu bir okuma masası duruyor. '
          'Üstünde sönmüş bir gaz lambası ve yarım kalmış kâğıtlar var.',
    ),
    V2WallModel(
      id: 'wall_cabinet',
      name: 'Dolap Duvarı',
      v2ImagePath: 'assets/images/v2/wall_cabinet.png',
      fallbackImagePath: 'assets/images/item_2.png',
      blindDescription:
          'Önünde camlı, uzun bir kitap dolabı yükseliyor. '
          'Cam kapağı kilitli.',
    ),
    V2WallModel(
      id: 'wall_painting',
      name: 'Tablo Duvarı',
      v2ImagePath: 'assets/images/v2/wall_painting.png',
      fallbackImagePath: 'assets/images/item_3.png',
      blindDescription:
          'Duvarda yaldız çerçeveli büyük bir tablo asılı. '
          'Bir kenarı duvardan hafifçe ayrılmış gibi duruyor.',
    ),
    V2WallModel(
      id: 'wall_door',
      name: 'Kapı Duvarı',
      v2ImagePath: 'assets/images/v2/wall_door.png',
      fallbackImagePath: 'assets/images/item_4.png',
      blindDescription:
          'Odanın en karanlık köşesinde demir kuşaklı ağır bir meşe kapı ve '
          'üzerinde büyük bir demir kilit duruyor.',
    ),
  ];

  static String getWallBlindDescription(String wallId, Set<String> flags) {
    switch (wallId) {
      case 'wall_desk':
        if (flags.contains('lamp_lifted') &&
            !flags.contains('brass_key_taken')) {
          return 'Önünde tozlu okuma masası duruyor. Gaz lambası kenara çekilmiş '
              've altında küçük bir şey parlıyor.';
        }
        if (flags.contains('brass_key_taken')) {
          return 'Önünde tozlu okuma masası duruyor. Üstünde sönmüş gaz lambası '
              've eski kapanış notu var.';
        }
        return 'Önünde tozlu bir okuma masası duruyor. Üstünde sönmüş bir gaz '
            'lambası ve yarım kalmış kâğıtlar var.';
      case 'wall_cabinet':
        if (flags.contains('cabinet_unlocked')) {
          return 'Önünde camlı kitap dolabı duruyor. Kapağı açık ve içeride '
              'eski kitaplar duruyor.';
        }
        return 'Önünde camlı, uzun bir kitap dolabı yükseliyor. Cam kapağı kilitli.';
      case 'wall_painting':
        if (flags.contains('iron_key_taken')) {
          return 'Yaldızlı tablo yana açılmış, arkasındaki çelik kasa açık ve boş.';
        }
        if (flags.contains('safe_unlocked')) {
          return 'Yaldızlı tablo yana açılmış, arkasındaki çelik kasa açık duruyor.';
        }
        if (flags.contains('painting_opened')) {
          return 'Yaldızlı tablo yana açılmış, arkasında şifreli bir çelik kasa bulunuyor.';
        }
        return 'Duvarda yaldız çerçeveli büyük bir tablo asılı. '
            'Bir kenarı duvardan hafifçe ayrılmış gibi duruyor.';
      case 'wall_door':
        return 'Odanın en karanlık köşesinde demir kuşaklı ağır bir meşe kapı ve '
            'üzerinde büyük bir demir kilit duruyor.';
      default:
        return '';
    }
  }

  static String getCloseupImagePath(String wallId, Set<String> flags) {
    switch (wallId) {
      case 'wall_desk':
        if (flags.contains('brass_key_taken')) {
          return 'assets/images/v2/desk_lamp_empty.png';
        }
        if (flags.contains('lamp_lifted')) {
          return 'assets/images/v2/desk_lamp_lifted.png';
        }
        return 'assets/images/v2/desk_closeup.png';
      case 'wall_cabinet':
        if (flags.contains('cabinet_unlocked')) {
          return 'assets/images/v2/cabinet_open_closeup.png';
        }
        return 'assets/images/v2/cabinet_closed_closeup.png';
      case 'wall_painting':
        if (flags.contains('iron_key_taken')) {
          return 'assets/images/v2/painting_safe_empty.png';
        }
        if (flags.contains('safe_unlocked')) {
          return 'assets/images/v2/painting_safe_open.png';
        }
        if (flags.contains('painting_opened')) {
          return 'assets/images/v2/painting_safe_closed.png';
        }
        return 'assets/images/v2/wall_painting.png';
      case 'wall_door':
        return 'assets/images/v2/door_closeup.png';
      default:
        return 'assets/images/v2/desk_closeup.png';
    }
  }

  static String getCloseupStateLabel(String wallId, Set<String> flags) {
    switch (wallId) {
      case 'wall_desk':
        if (flags.contains('brass_key_taken')) return 'Pirinç Anahtar Alındı';
        if (flags.contains('lamp_lifted')) return 'Lamba Kaldırıldı';
        return 'Masa Yakın Çekim';
      case 'wall_cabinet':
        if (flags.contains('cabinet_unlocked')) return 'Dolap Açık';
        return 'Dolap Kilitli';
      case 'wall_painting':
        if (flags.contains('iron_key_taken')) return 'Kasa Boş';
        if (flags.contains('safe_unlocked')) return 'Kasa Açık';
        if (flags.contains('painting_opened')) return 'Kasa Ortaya Çıktı';
        return 'Tablo Kapalı';
      case 'wall_door':
        if (flags.contains('door_unlocked')) return 'Kapı Açık';
        return 'Kapı Kilitli';
      default:
        return 'Yakın Çekim';
    }
  }

  static List<V2HotspotModel> getActiveHotspots(
    String wallId,
    Set<String> flags,
  ) {
    switch (wallId) {
      case 'wall_desk':
        return [
          const V2HotspotModel(
            id: 'hs_letter',
            name: 'Eski Mektup',
            blindDescription:
                'Masanın sol yanında sararmış, el yazısıyla yazılmış bir not duruyor.',
            x: 0.12,
            y: 0.50,
            width: 0.34,
            height: 0.22,
          ),
          const V2HotspotModel(
            id: 'hs_lamp',
            name: 'Gaz Lambası',
            blindDescription:
                'Masanın üzerinde sönmüş, ağır camlı bir gaz lambası var.',
            x: 0.52,
            y: 0.28,
            width: 0.36,
            height: 0.36,
          ),
          if (flags.contains('lamp_lifted') &&
              !flags.contains('brass_key_taken'))
            const V2HotspotModel(
              id: 'hs_brass_key',
              name: 'Küçük Pirinç Anahtar',
              blindDescription:
                  'Kaldırılan gaz lambasının altında küçük bir pirinç anahtar parlıyor.',
              x: 0.56,
              y: 0.65,
              width: 0.26,
              height: 0.15,
            ),
        ];
      case 'wall_cabinet':
        return [
          if (!flags.contains('cabinet_unlocked'))
            const V2HotspotModel(
              id: 'hs_cabinet_lock',
              name: 'Pirinç Kilit',
              blindDescription:
                  'Kitap dolabının cam kapağında küçük pirinç bir kilit bulunuyor.',
              x: 0.36,
              y: 0.42,
              width: 0.28,
              height: 0.24,
            ),
          if (flags.contains('cabinet_unlocked'))
            const V2HotspotModel(
              id: 'hs_book',
              name: 'Eski Deri Kitap',
              blindDescription:
                  'Açılan rafta sırtı yaldızlı eski bir deri kitap duruyor.',
              x: 0.28,
              y: 0.36,
              width: 0.44,
              height: 0.30,
            ),
        ];
      case 'wall_painting':
        return [
          if (!flags.contains('painting_opened'))
            const V2HotspotModel(
              id: 'hs_painting',
              name: 'Yaldızlı Tablo',
              blindDescription:
                  'Yaldız çerçeveli büyük tablonun bir kenarı duvardan hafifçe ayrılmış.',
              x: 0.18,
              y: 0.22,
              width: 0.64,
              height: 0.52,
            ),
          if (flags.contains('painting_opened') &&
              !flags.contains('safe_unlocked'))
            const V2HotspotModel(
              id: 'hs_safe_dial',
              name: 'Çelik Kasa Şifresi',
              blindDescription:
                  'Tablonun arkasında dört haneli şifre kilidi olan çelik bir kasa var.',
              x: 0.28,
              y: 0.32,
              width: 0.44,
              height: 0.34,
            ),
          if (flags.contains('safe_unlocked') &&
              !flags.contains('iron_key_taken'))
            const V2HotspotModel(
              id: 'hs_iron_key',
              name: 'Büyük Demir Anahtar',
              blindDescription:
                  'Açık kasanın içinde ağır ve iri bir demir anahtar duruyor.',
              x: 0.32,
              y: 0.42,
              width: 0.36,
              height: 0.24,
            ),
        ];
      case 'wall_door':
        return const [
          V2HotspotModel(
            id: 'hs_door_lock',
            name: 'Demir Kapı Kilidi',
            blindDescription:
                'Ağır meşe kapının ortasında kalın bir demir kilit var.',
            x: 0.34,
            y: 0.38,
            width: 0.32,
            height: 0.28,
          ),
        ];
      default:
        return const [];
    }
  }
}
