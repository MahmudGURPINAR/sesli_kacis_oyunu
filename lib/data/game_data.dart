/// Gece Yarısı Kütüphanesi - Oyun verileri
///
/// 4 adımlı zincir:
/// obj_1 Okuma Masası -> pirinç anahtar
/// obj_2 Camlı Kitap Dolabı -> kasa şifresi notu (1894)
/// obj_3 Duvar Kasası -> çıkış kapısının demir anahtarı
/// obj_4 Çıkış Kapısı -> kaçış (oyun biter)
///
/// Not: Şifre okunuş metinlerinde rakam rakam yazıldı ("bir, sekiz, dokuz, dört")
/// çünkü TTS "1894" yazısını "bin sekiz yüz doksan dört" diye okuyor.
/// Kod kontrolü için passcode alanı rakam olarak '1894' tutuluyor.
class PuzzleObject {
  final String id;
  final String name;
  final String imagePath;
  final String singleTapText;
  final String lockedText;
  final String solvedText;
  final String alreadySolvedText;
  final String? requiredItemId;
  final String? passcode;
  final String hintContext;

  const PuzzleObject({
    required this.id,
    required this.name,
    required this.imagePath,
    required this.singleTapText,
    required this.lockedText,
    required this.solvedText,
    required this.alreadySolvedText,
    required this.requiredItemId,
    required this.passcode,
    required this.hintContext,
  });
}

class GameData {
  static const String gameTitle = "Gece Yarısı Kütüphanesi";

  static const String storyIntro =
      "Eski şehir kütüphanesinde ders çalışırken uyuyakaldın. "
      "Gözlerini açtığında saat gece yarısını geçmiş, ışıklar sönmüş ve büyük kapı kilitlenmiş. "
      "Kütüphaneci Nuri Bey yedek anahtarları hep bu odada saklardı. "
      "Odada dört nesne var: okuma masası, camlı kitap dolabı, tablonun arkasındaki duvar kasası ve çıkış kapısı. "
      "Kontroller şöyle. "
      "Nesneler arasında gezmek için sağa ya da sola kaydır. "
      "Bulunduğun nesneyi dinlemek için tek tıkla. "
      "Etkileşime girmek ya da şifre girmek için çift tıkla. "
      "Takılırsan ekrana uzun bas, yapay zekâ sana ipucu versin. "
      "Haydi, sabah olmadan buradan çık!";

  static const String victoryMessage =
      "Tebrikler! Gece yarısı kütüphanesinden kaçmayı başardın. "
      "Nuri Bey'in gizli anahtar zincirini çözdün ve özgürlüğüne kavuştun. "
      "Oynadığın için teşekkürler!";

  static const String fullScenarioForAI =
      "Oyunun adı Gece Yarısı Kütüphanesi. "
      "Oyuncu eski bir şehir kütüphanesinde uyuyakalmış, gece yarısı uyanmış ve kapı kilitli. "
      "Odada dört nesne var ve bunlar sırayla çözülmeli. "
      "1) Okuma Masası (obj_1): Kilitli değil. Oyuncu masayı çift tıklayarak inceler, "
      "gaz lambasının altından kitap dolabının pirinç anahtarını bulur. "
      "2) Camlı Kitap Dolabı (obj_2): Açmak için masadan bulunan pirinç anahtar gerekir. "
      "Dolap açılınca Kütüphanenin Tarihi kitabından bir not düşer. "
      "Notta kasanın şifresinin kütüphanenin kuruluş yılı olduğu yazar: 1894. "
      "3) Duvar Kasası (obj_3): Büyük bir tablonun arkasına gizlenmiştir. "
      "Açmak için önce kitap dolabının açılmış olması ve dört haneli şifrenin (1894) girilmesi gerekir. "
      "Kasa açılınca çıkış kapısının ağır demir anahtarı alınır. "
      "4) Çıkış Kapısı (obj_4): Açmak için kasadan çıkan demir anahtar gerekir. "
      "Anahtar alındıktan sonra kapıya çift tıklanınca oyuncu kaçar ve oyun biter. "
      "Kontroller: sağa ya da sola kaydırarak nesneler arasında gezilir, "
      "tek tıkla nesne dinlenir, çift tıkla etkileşime girilir veya şifre girilir, "
      "ekrana uzun basınca ipucu alınır. "
      "Şifre ipucu verirken doğrudan söylenmemeli; oyuncu kitap dolabındaki nota ve kuruluş yılına yönlendirilmeli.";

  static final List<PuzzleObject> objects = [
    const PuzzleObject(
      id: 'obj_1',
      name: "Okuma Masası",
      imagePath: 'assets/images/item_1.png',
      singleTapText:
          "Şu an eski ahşap okuma masasının önündesin. "
          "Masada sönmüş bir gaz lambası ve dağınık kâğıtlar var. "
          "İncelemek için çift tıkla.",
      lockedText: "Bu masa kilitli değil. İncelemek için çift tıkla.",
      solvedText:
          "Gaz lambasını kaldırdın ve altında küçük, pirinç bir anahtar buldun. "
          "Anahtarın etiketinde Kitap Dolabı yazıyor. "
          "Şimdi camlı kitap dolabına gidebilirsin.",
      alreadySolvedText:
          "Masayı zaten inceledin. Buradan kitap dolabının pirinç anahtarını almıştın.",
      requiredItemId: null,
      passcode: null,
      hintContext:
          "Bu ilk adım ve kilitli değil. Oyuncunun masayı çift tıklayarak incelemesi yeterli. "
          "Gaz lambasının altında kitap dolabının pirinç anahtarı var.",
    ),
    const PuzzleObject(
      id: 'obj_2',
      name: "Camlı Kitap Dolabı",
      imagePath: 'assets/images/item_2.png',
      singleTapText:
          "Şu an camlı ve kilitli bir kitap dolabının önündesin. "
          "Kapağında küçük bir anahtar deliği var. "
          "Açmayı denemek için çift tıkla.",
      lockedText:
          "Dolap kilitli. Açmak için küçük bir anahtar gerekiyor. "
          "Önce odadaki masaya bakmalısın.",
      solvedText:
          "Pirinç anahtar kilide tam oturdu ve dolap açıldı. "
          "Raftaki Kütüphanenin Tarihi kitabını aldın, sayfaların arasından bir not düştü. "
          "Notta şöyle yazıyor: Kasanın şifresi kütüphanenin kuruluş yılıdır. "
          "Bir, sekiz, dokuz, dört. "
          "Bu şifreyi unutma.",
      alreadySolvedText:
          "Dolabı zaten açtın. Nottaki kasa şifresi: bir, sekiz, dokuz, dört.",
      requiredItemId: 'obj_1',
      passcode: null,
      hintContext:
          "Dolabı açmak için okuma masasında, gaz lambasının altında bulunan pirinç anahtar gerekir. "
          "Dolap açılınca kitaptan düşen notta kasa şifresi yazar: kütüphanenin kuruluş yılı 1894. "
          "Oyuncu şifreyi unuttuysa dolaba tekrar tıklayarak notu yeniden dinleyebilir.",
    ),
    const PuzzleObject(
      id: 'obj_3',
      name: "Duvar Kasası",
      imagePath: 'assets/images/item_3.png',
      singleTapText:
          "Şu an büyük bir tablonun arkasına gizlenmiş çelik duvar kasasının önündesin. "
          "Kasada dört haneli bir şifre kilidi var. "
          "Şifreyi girmek için çift tıkla.",
      lockedText:
          "Kasanın şifresini henüz bilmiyorsun. "
          "Şifre kitap dolabının içinde bir yerde saklı olabilir.",
      solvedText:
          "Şifre doğru! Kasanın kapağı açıldı. "
          "İçinden üzerinde Çıkış yazan ağır, demir bir anahtar aldın. "
          "Artık çıkış kapısına gidebilirsin.",
      alreadySolvedText:
          "Kasa zaten açık ve boş. Çıkış kapısının demir anahtarı artık sende.",
      requiredItemId: 'obj_2',
      passcode: '1894',
      hintContext:
          "Kasanın şifresi 1894 ve kitap dolabından düşen notta yazıyor; bu kütüphanenin kuruluş yılı. "
          "Şifreyi asla doğrudan söyleme. Oyuncuyu nottaki kuruluş yılına yönlendir "
          "veya dolaba tekrar tıklayarak notu yeniden dinleyebileceğini hatırlat. "
          "Doğru şifre girilince çıkış kapısının demir anahtarı alınır.",
    ),
    const PuzzleObject(
      id: 'obj_4',
      name: "Çıkış Kapısı",
      imagePath: 'assets/images/item_4.png',
      singleTapText:
          "Şu an kütüphanenin büyük meşe çıkış kapısının önündesin. "
          "Kapı kalın bir demir kilitle kapalı. "
          "Açmayı denemek için çift tıkla.",
      lockedText:
          "Kapı kilitli ve kıpırdamıyor. Bu kilit için ağır, demir bir anahtar lazım.",
      solvedText:
          "Demir anahtarı kilide soktun ve çevirdin. "
          "Kapı gıcırdayarak açıldı, serin gece havası yüzüne çarptı. Özgürsün!",
      alreadySolvedText: "Kapı zaten açık. Kütüphaneden çıktın.",
      requiredItemId: 'obj_3',
      passcode: null,
      hintContext:
          "Kapıyı açmak için duvar kasasından çıkan ağır demir anahtar gerekir. "
          "Anahtar alındıktan sonra kapıya çift tıklamak oyunu bitirir.",
    ),
  ];
}
