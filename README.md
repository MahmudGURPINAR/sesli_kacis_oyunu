# Gece Yarısı Kütüphanesi

Flutter ile geliştirilmiş, standart görsel mod ile tam sesli görme engelli modunu tek bir oyun motoru üzerinde birleştiren 360° kaçış odası oyunudur.

Oyuncu gece yarısı kilitli kaldığı eski bir şehir kütüphanesinde dört duvarı inceleyerek notları okur, eşyaları toplar, kilitleri ve şifreli kasayı çözerek çıkış kapısına ulaşır.

## Temel Özellikler

- **Çift Modlu Erişilebilirlik:** Standart görsel inceleme modu ile saf siyah ekran ve dokunma/kaydırma jestlerine dayalı görme engelli modu aynı oyun durumu üzerinde senkronize çalışır; giriş ekranından veya oyun içi üst çubuktan modlar arasında geçiş yapılabilir.
- **4 Duvarlı 360° Oda ve Oransal Hitbox Sistemi:** Çalışma Masası, Kitap Dolabı, Yaldızlı Tablo ve Çıkış Kapısı bölümleri arasında kesintisiz 360° dönüş sağlanır. Yakın çekim sahneleri ve 0.0–1.0 aralığındaki oransal etkileşim alanları farklı ekran boyutlarına tutarlı biçimde uyum sağlar.
- **Hibrit Ses Motoru (239 Hazır Kayıt + TTS) ve 9 Ses Efekti:** Sabit oyun anlatımları ve geri bildirimler 239 hazır Türkçe MP3 seslendirme kaydından oynatılır; dinamik üretilen ipuçlarında sistem otomatik olarak cihazın Türkçe `flutter_tts` motoruna geçer. Etkileşimler 9 ayrı ortam ve nesne ses efektiyle desteklenir.
- **Bağlama Duyarlı Gemini API İpucu Sistemi:** Oyuncunun bulunduğu duvarı, yakın çekim durumunu, ilerleme bayraklarını ve envanterini analiz ederek cevabı doğrudan vermeden 1–2 cümlelik yönlendirici ipuçları üretir.
- **Otomatik Android Release APK Derlemesi:** GitHub Actions iş akışı ile her sürümde otomatik Android Release APK çıktısı üretilir.

## Klasör Yapısı

```text
lib/
├── main.dart                  # Uygulama giriş noktası, .env yükleme ve tema ayarları
├── screens/                   # Giriş, 360° oyun sahnesi, belge okuyucu, şifre ve zafer ekranları
├── data/                      # Duvar, nesne, oransal hitbox, metin ve ses kaydı eşleşme verileri
└── services/                  # Hibrit seslendirme/SFX servisi ve Gemini REST API ipucu servisi
```

## Kurulum ve Çalıştırma

### 1. Bağımlılıkları Yükleme

```bash
flutter pub get
```

### 2. Ortam Değişkeni (.env) Tanımlama

Proje kök dizininde `.env` dosyasını oluşturun ve Gemini API anahtarınızı ekleyin:

```env
GEMINI_API_KEY=your_api_key_here
```

### 3. Uygulamayı Çalıştırma

Bağlı mobil cihazda veya emülatörde çalıştırmak için:

```bash
flutter run
```

Web (Chrome) üzerinde çalıştırmak için:

```bash
flutter run -d chrome
```

### Hazır Android APK

Derleme ortamı kurmadan Android cihazda denemek için deponun **GitHub Releases** sayfasındaki **`v2.0`** sürümünden hazır Release APK dosyasını indirebilirsiniz.

## Geliştiriciler

- Mahmud Gürpınar
- Semih Karaağaç
