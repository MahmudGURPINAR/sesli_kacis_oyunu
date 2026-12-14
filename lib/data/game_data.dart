/// Gece Yarısı Kütüphanesi - Oyun verileri
///
/// 4 adımlı zincir:
/// obj_1 Okuma Masası -> mektup + pirinç anahtar (başında kitap işareti)
/// obj_2 Camlı Kitap Dolabı -> kütüphanenin kuruluş yılı (1894) + "sırlarım doğduğum yılda saklı" notu
/// obj_3 Duvar Kasası (tablonun arkasında) -> şifre 1894 -> iri demir anahtar
/// obj_4 Çıkış Kapısı -> kaçış (oyun biter)
///
/// Metinler bilerek dolaylı yazıldı: bir sonraki adımı doğrudan söylemiyor,
/// ipuçlarını birleştirmek oyuncuya (ve takılırsa Gemini ipucuna) kalıyor.
///
/// Şifre okunuş metinlerinde rakam rakam yazıldı ("bir, sekiz, dokuz, dört")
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
      "Yaşlı kütüphaneci Nuri Bey'in, yedek anahtarlarını bu odada bir yerlere sakladığı söylenir. "
      "Karanlıkta dört şey seçebiliyorsun: bir okuma masası, camlı bir kitap dolabı, duvarda asılı bir tablo ve büyük bir kapı. "
      "Görme engelli modunda nesneler arasında gezmek için sağa ya da sola kaydır, "
      "bulunduğun yeri dinlemek için tek tıkla, yaklaşmak ya da şifre girmek için çift tıkla. "
      "Standart modda nesneye bir kez dokunman yeterli. "
      "Takıldığında ekrana uzun bas, yapay zekâ sana ipucu versin. "
      "Haydi, sabah olmadan buradan çık!";

  static const String victoryMessage =
      "Tebrikler! Gece yarısı kütüphanesinden kaçmayı başardın. "
      "Nuri Bey'in gizli anahtar zincirini çözdün ve özgürlüğüne kavuştun. "
      "Oynadığın için teşekkürler!";

  static const String fullScenarioForAI =
      "Oyunun adı Gece Yarısı Kütüphanesi. "
      "Oyuncu eski bir şehir kütüphanesinde uyuyakalmış, gece yarısı uyanmış ve kapı kilitli. "
      "Kütüphaneci Nuri Bey yedek anahtarlarını odada saklamış. "
      "Odada dört nesne var ve bunlar sırayla çözülmeli. Oyun metinleri bilerek dolaylı yazıldı, "
      "bir sonraki adımı açıkça söylemiyor. "
      "1) Okuma Masası (obj_1): Kilitli değil. Masada bir gaz lambası ve Nuri Bey'in yarım mektubu var. "
      "Mektupta anahtarlarını ışığın altında sakladığı yazar. Lambanın altında küçük, pirinç bir anahtar bulunur; "
      "anahtarın başında minik bir kitap işareti oyulmuştur. Bu işaret anahtarın kitap dolabına ait olduğunu ima eder. "
      "2) Camlı Kitap Dolabı (obj_2): Pirinç anahtarla açılır. İçindeki Kütüphanenin Tarihi kitabının ilk sayfasında "
      "kütüphanenin kapılarının ilk kez 1894 yılında açıldığı yazar. Sayfa kenarında 'Sırlarım doğduğum yılda saklı' notu vardır. "
      "Doğduğum yıl, kütüphanenin kuruluş yılı yani kasa şifresidir. "
      "3) Duvar Kasası (obj_3): Duvardaki yaldız çerçeveli tablonun arkasına gizlenmiş, dört haneli şifre kilidi olan çelik bir kasa. "
      "Kitap dolabı açılmadan şifreye ulaşılamaz. Doğru şifre 1894'tür. Kasada iri, demir bir anahtar vardır. "
      "4) Çıkış Kapısı (obj_4): Demir kuşaklı büyük meşe kapı. Pirinç anahtar bu kilide uymaz; "
      "kasadan çıkan iri demir anahtar gerekir. Kapı açılınca oyun biter. "
      "Kontroller: görme engelli modunda sağa ya da sola kaydırarak nesneler arasında gezilir, "
      "tek tıkla nesne dinlenir, çift tıkla etkileşime girilir veya şifre girilir. "
      "Standart modda tek dokunuşla etkileşime girilir. Ekrana uzun basınca ipucu alınır. "
      "İpucu verirken kademeli ol: önce oyuncunun dikkatini doğru nesneye ya da doğru ayrıntıya çek, "
      "cevabı ve şifreyi asla doğrudan söyleme. Şifre için oyuncuyu kitaptaki yıl ile kenardaki notu birleştirmeye yönlendir.";

  static final List<PuzzleObject> objects = [
    const PuzzleObject(
      id: 'obj_1',
      name: "Okuma Masası",
      imagePath: 'assets/images/item_1.png',
      singleTapText:
          "Şu an tozlu bir okuma masasının başındasın. "
          "Üstünde sönmüş bir gaz lambası, yarım kalmış bir mektup ve mürekkebi kurumuş bir kalem duruyor. "
          "Yaklaşmak için çift tıkla.",
      lockedText:
          "Masanın üstü dağınık ama kilitli bir şey yok. Yaklaşmak için çift tıkla.",
      solvedText:
          "Mektubu okudun. Titrek bir el yazısıyla şöyle yazıyor: "
          "Anahtarlarımı hep ışığın altında saklarım. Nuri. "
          "Gaz lambasını kaldırınca altında küçük, pirinç bir anahtar parladı. "
          "Anahtarın başına minik bir kitap işareti oyulmuş. Anahtarı cebine koydun.",
      alreadySolvedText:
          "Masada sönmüş lambadan ve Nuri Bey'in mektubundan başka bir şey kalmadı. "
          "Başında kitap işareti olan pirinç anahtar cebinde.",
      requiredItemId: null,
      passcode: null,
      hintContext:
          "İlk adım, kilitli değil. Oyuncu masaya yaklaşıp incelemeli. "
          "Mektup anahtarın ışığın altında olduğunu söyler; ışık gaz lambasıdır. "
          "Lambanın altındaki pirinç anahtarın başındaki kitap işareti, anahtarın kitap dolabına ait olduğunu ima eder. "
          "Oyuncu anahtarı aldıysa ama nereye kullanacağını bilmiyorsa anahtarın üzerindeki işarete dikkat çek.",
    ),
    const PuzzleObject(
      id: 'obj_2',
      name: "Camlı Kitap Dolabı",
      imagePath: 'assets/images/item_2.png',
      singleTapText:
          "Şu an camlı, uzun bir kitap dolabının önündesin. "
          "Camın ardında solmuş ciltler sıralanmış, kapağında küçük bir kilit var. "
          "Yaklaşmak için çift tıkla.",
      lockedText:
          "Cam kapak kıpırdamıyor. Bu küçük kilit, zarif ve küçük bir anahtar istiyor gibi.",
      solvedText:
          "Pirinç anahtar kilide oturdu ve cam kapak gıcırdayarak açıldı. "
          "Raflarda sırtı yaldızlı tek bir kitap dikkatini çekiyor: Kütüphanenin Tarihi. "
          "İlk sayfasında şöyle yazıyor: Bu kapılar ilk kez şu yılda açıldı: bir, sekiz, dokuz, dört. "
          "Sayfanın kenarına kurşun kalemle küçük bir not düşülmüş: Sırlarım, doğduğum yılda saklı.",
      alreadySolvedText:
          "Dolap açık. Kitabın ilk sayfası hâlâ aklında: "
          "Bu kapılar ilk kez bir, sekiz, dokuz, dört yılında açıldı. "
          "Kenardaki not ise şöyle diyordu: Sırlarım, doğduğum yılda saklı.",
      requiredItemId: 'obj_1',
      passcode: null,
      hintContext:
          "Dolap, masadaki gaz lambasının altından çıkan pirinç anahtarla açılır. "
          "Oyuncu anahtarı bulmadıysa onu masadaki mektuba ve ışığa yönlendir, anahtarın yerini doğrudan söyleme. "
          "Dolap açılınca kitaptan kütüphanenin kuruluş yılı (1894) ve 'Sırlarım doğduğum yılda saklı' notu öğrenilir. "
          "Oyuncu yılı unuttuysa dolaba tekrar yaklaşarak sayfayı yeniden okuyabilir.",
    ),
    const PuzzleObject(
      id: 'obj_3',
      name: "Duvar Kasası",
      imagePath: 'assets/images/item_3.png',
      singleTapText:
          "Şu an duvarda asılı, yaldız çerçeveli büyük bir tablonun önündesin. "
          "Tablonun bir kenarı duvardan hafifçe ayrılmış, arkasından soğuk bir metal parıltısı sızıyor. "
          "Yaklaşmak için çift tıkla.",
      lockedText:
          "Tabloyu yana kaydırdın. Arkasında dört haneli şifre kilidi olan çelik bir kasa var. "
          "Ama hangi rakamları çevireceğine dair henüz hiçbir fikrin yok.",
      solvedText:
          "Son rakam da yerine oturdu ve kasanın kapağı ağır ağır açıldı. "
          "İçinde, avucunu dolduran iri ve soğuk, demir bir anahtar var. "
          "Bu anahtar, odadaki küçük kilitlerin hiçbirine fazla büyük.",
      alreadySolvedText:
          "Kasa açık ve boş. İri demir anahtar artık sende.",
      requiredItemId: 'obj_2',
      passcode: '1894',
      hintContext:
          "Kasa tablonun arkasındadır. Kitap dolabı açılmadan şifre öğrenilemez. "
          "Şifre 1894: kitaptaki kuruluş yılı ile 'Sırlarım doğduğum yılda saklı' notu birleştirilerek bulunur. "
          "Şifreyi asla doğrudan söyleme. Oyuncuyu kitaptaki yıla ve kenardaki nota yönlendir, "
          "ya da dolaba tekrar yaklaşarak sayfayı yeniden dinleyebileceğini hatırlat. "
          "Doğru şifre girilince iri demir anahtar alınır.",
    ),
    const PuzzleObject(
      id: 'obj_4',
      name: "Çıkış Kapısı",
      imagePath: 'assets/images/item_4.png',
      singleTapText:
          "Şu an odanın en karanlık köşesinde, demir kuşaklı büyük bir meşe kapının önündesin. "
          "Aralığından serin gece havası sızıyor. "
          "Yaklaşmak için çift tıkla.",
      lockedText:
          "Kapıyı zorladın ama kocaman demir kilit yerinden bile oynamadı. "
          "Bu kilit, küçük bir anahtarla açılacak türden değil.",
      solvedText:
          "İri demir anahtar kilide tam oturdu. "
          "Kapı uzun bir gıcırtıyla açıldı ve serin gece havası yüzüne çarptı. Özgürsün!",
      alreadySolvedText: "Kapı ardına kadar açık. Kütüphaneden çıktın.",
      requiredItemId: 'obj_3',
      passcode: null,
      hintContext:
          "Kapı, pirinç anahtarla değil, tablonun arkasındaki kasadan çıkan iri demir anahtarla açılır. "
          "Oyuncu kasayı açmadıysa onu duvardaki tabloya yönlendir. "
          "Demir anahtar alındıktan sonra kapıya yaklaşmak oyunu bitirir.",
    ),
  ];
}
