/// V2 Adım 2 geçici oda sözleşmesi.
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

class V2TempData {
  static const String storyIntroVisual =
      'Gece yarısı kütüphanesinde gözlerini açtın. Ağır meşe kapı kilitli. '
      'Çıkış yolunu bulmak için odanın dört duvarını dikkatlice incele.';

  static const String storyIntroBlind =
      'Gece yarısı kütüphanesinde gözlerini açtın. Ağır meşe kapı kilitli. '
      'Duvarlar arasında dönmek için sağa veya sola kaydır. '
      'Dinlemek için tek tıkla, ipucu için uzun bas. '
      'Şu an Masa Duvarı önündesin.';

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
          'Raflarda eski ciltler sıralanmış ve kapağında küçük bir kilit var.',
    ),
    V2WallModel(
      id: 'wall_painting',
      name: 'Tablo Duvarı',
      v2ImagePath: 'assets/images/v2/wall_painting.png',
      fallbackImagePath: 'assets/images/item_3.png',
      blindDescription:
          'Duvarda yaldız çerçeveli büyük bir tablo asılı. '
          'Bir kenarı duvardan hafifçe ayrılmış ve arkasından soğuk bir metal parıltısı sızıyor.',
    ),
    V2WallModel(
      id: 'wall_door',
      name: 'Kapı Duvarı',
      v2ImagePath: 'assets/images/v2/wall_door.png',
      fallbackImagePath: 'assets/images/item_4.png',
      blindDescription:
          'Odanın en karanlık köşesinde demir kuşaklı ağır bir meşe kapı duruyor. '
          'Aralığından serin gece havası sızıyor.',
    ),
  ];
}
