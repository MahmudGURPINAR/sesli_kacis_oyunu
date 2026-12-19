import 'package:flutter/material.dart';
import '../data/v2_game_data.dart';
import '../services/audio_service.dart';
import 'game_screen.dart';

/// Oyunun başlangıç ekranı: standart görsel giriş ile görme engelli siyah ekran modunu yönetir.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  // --- BÖLÜM: RENK SABİTLERİ VE EKRAN DURUM DEĞİŞKENLERİ ---

  // Görsel tema zemin ve yazı renkleri.
  static const Color _bgDark = Color(0xFF0C0A08);
  static const Color _ivoryCream = Color(0xFFEDE3D0);
  // Açılışta ve boş ekrana dokunulduğunda okunacak sabit karşılama metni.
  static const String _welcomeAnnouncement = V2GameData.homeBlindPrompt;

  // Açılış seslendirmesi ve tıklama efektleri için yerel ses servisi örneği.
  final AudioService _audioService = AudioService();
  // Açılış metinlerinin ekrana yumuşak giriş animasyonu için kontrolcü.
  late final AnimationController _fadeController;
  late final Animation<double> _fadeAnimation;
  // Görme engelli siyah ekran modunun aktif olup olmadığını tutar.
  bool _isBlindMode = false;
  // Çift tıklama ile GameScreen'in birden fazla kez açılmasını önleyen kilit bayrağı.
  bool _isNavigating = false;

  // --- BÖLÜM: YAŞAM DÖNGÜSÜ VE SESLENDİRME AKIŞI ---

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    );
    _fadeController.forward();
    _initAudioAndAnnounce();
  }

  /// Ses motorunu başlatır ve açılış yönlendirme anonsunu seslendirir.
  Future<void> _initAudioAndAnnounce() async {
    await _audioService.init();
    if (!mounted || _isNavigating) return;
    await _audioService.speak(_welcomeAnnouncement);
  }

  /// Ekrana tek dokunuş: görme engelli modda oyunu başlatır, görsel modda açılış anonsunu yineler.
  void _onScreenTap() {
    if (_isNavigating) return;
    if (_isBlindMode) {
      _startGame(isBlindMode: true);
    } else {
      _audioService.speak(_welcomeAnnouncement);
    }
  }

  /// Uzun basma ile görme engelli siyah ekran modunu açar veya kapatır ve durumu seslendirir.
  void _toggleBlindMode() {
    if (_isNavigating) return;
    setState(() {
      _isBlindMode = !_isBlindMode;
    });
    _audioService.playEffect(V2GameData.sfxTap);
    if (_isBlindMode) {
      _audioService.speak(
        'Görme engelli modu açıldı. Oyuna başlamak için ekranın herhangi bir yerine dokun. '
        'Kapatmak için tekrar uzun bas.',
      );
    } else {
      _audioService.speak('Görme engelli modu kapatıldı.');
    }
  }

  // --- BÖLÜM: SAYFA YÖNLENDİRMESİ VE MOD SENKRONİZASYONU ---

  /// Oyun içinde görme engelli modu değiştiğinde açılış ekranının durumunu senkronize eder.
  void _syncBlindModeFromGame(bool isBlindMode) {
    if (!mounted || _isBlindMode == isBlindMode) return;
    setState(() {
      _isBlindMode = isBlindMode;
    });
  }

  /// Seçili modla GameScreen ekranına geçer; görme engelli modda parlamasız anlık geçiş kullanır.
  Future<void> _startGame({required bool isBlindMode}) async {
    if (_isNavigating) return;
    _isNavigating = true;

    // Yeni ekranın açılış anlatımıyla çakışmaması için mevcut sesi durdurur.
    await _audioService.playEffect(V2GameData.sfxTap);
    await _audioService.stopSpeaking();
    if (!mounted) return;

    // Görme engelli modda geçiş parlamasını önlemek için sıfır süreli opak rota oluşturulur.
    final Route<void> route = isBlindMode
        ? PageRouteBuilder<void>(
            opaque: true,
            transitionDuration: Duration.zero,
            reverseTransitionDuration: Duration.zero,
            pageBuilder: (context, animation, secondaryAnimation) {
              return GameScreen(
                initialBlindMode: true,
                onBlindModeChanged: _syncBlindModeFromGame,
              );
            },
          )
        : MaterialPageRoute<void>(
            builder: (_) => GameScreen(
              initialBlindMode: false,
              onBlindModeChanged: _syncBlindModeFromGame,
            ),
          );

    await Navigator.push(context, route);

    if (mounted) {
      _isNavigating = false;
    }
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _audioService.dispose();
    super.dispose();
  }

  // --- BÖLÜM: EKRAN ARAYÜZÜ (GÖRME ENGELLİ VE STANDART GÖRSEL MOD) ---

  @override
  Widget build(BuildContext context) {
    // Görme engelli mod aktifse tüm görsel öğeler gizlenir ve tam ekran siyah jest alanı açılır.
    if (_isBlindMode) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _onScreenTap,
          onLongPress: _toggleBlindMode,
          child: const SizedBox.expand(),
        ),
      );
    }

    // Standart görsel açılış ekranı: tam ekran jest dinleyicisi + katmanlı arka plan ve içerik.
    return Scaffold(
      backgroundColor: _bgDark,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _onScreenTap,
        onLongPress: _toggleBlindMode,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Arka plan kütüphane görseli; yüklenemezse koyu gradyan yedeğine düşer.
            Image.asset(
              V2GameData.homeBgPath,
              fit: BoxFit.cover,
              alignment: Alignment.center,
              gaplessPlayback: true,
              errorBuilder: (context, error, stackTrace) {
                return const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFF181410), Color(0xFF0A0806)],
                    ),
                  ),
                );
              },
            ),
            // Metin okunabilirliğini artıran dikey koyu vinyet katmanı.
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0.0, 0.38, 0.72, 1.0],
                  colors: [
                    Color.fromARGB(130, 10, 8, 6),
                    Color.fromARGB(95, 10, 8, 6),
                    Color.fromARGB(175, 10, 8, 6),
                    Color.fromARGB(240, 10, 8, 6),
                  ],
                ),
              ),
            ),
            // Güvenli alan içinde yumuşak giriş animasyonlu ve taşmaya karşı kaydırılabilir içerik.
            SafeArea(
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: constraints.maxHeight,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 32.0,
                            vertical: 36.0,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              const SizedBox(height: 24),
                              _buildTitleSection(),
                              _buildActionSection(),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Üst-orta bölüm: ince pirinç ayırıcı çizgiler, ana oyun başlığı ve alt başlık.
  Widget _buildTitleSection() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Başlık üstü ince yatay ayırıcı çizgi.
        Container(
          width: 44,
          height: 0.8,
          color: const Color.fromARGB(135, 194, 158, 90),
        ),
        const SizedBox(height: 22),
        // Ana oyun başlığı.
        const Text(
          'GECE YARISI\nKÜTÜPHANESİ',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'serif',
            fontSize: 31,
            fontWeight: FontWeight.w500,
            letterSpacing: 4.4,
            height: 1.32,
            color: _ivoryCream,
            shadows: [
              Shadow(
                color: Color.fromARGB(220, 0, 0, 0),
                blurRadius: 20,
                offset: Offset(0, 4),
              ),
              Shadow(
                color: Color.fromARGB(160, 0, 0, 0),
                blurRadius: 6,
                offset: Offset(0, 1),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        // Başlık altı ince yatay ayırıcı çizgi.
        Container(
          width: 44,
          height: 0.8,
          color: const Color.fromARGB(135, 194, 158, 90),
        ),
        const SizedBox(height: 16),
        // Oyun türünü belirten alt başlık.
        const Text(
          'SESLİ KAÇIŞ OYUNU',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w400,
            letterSpacing: 4.2,
            color: Color.fromARGB(205, 194, 158, 90),
            shadows: [
              Shadow(
                color: Color.fromARGB(200, 0, 0, 0),
                blurRadius: 10,
                offset: Offset(0, 2),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Alt bölüm: "İçeri Gir" başlatma butonu, erişilebilirlik notu ve sürüm etiketi.
  Widget _buildActionSection() {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 280),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Standart görsel modda oyunu başlatan ana buton; uzun basmada görme engelli moda geçer.
          OutlinedButton(
            onPressed: () => _startGame(isBlindMode: false),
            onLongPress: _toggleBlindMode,
            style: OutlinedButton.styleFrom(
              backgroundColor: const Color.fromARGB(165, 14, 11, 9),
              foregroundColor: _ivoryCream,
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 28),
              side: const BorderSide(
                color: Color.fromARGB(175, 194, 158, 90),
                width: 1.0,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(5),
              ),
            ),
            child: const Text(
              'İçeri Gir',
              style: TextStyle(
                fontFamily: 'serif',
                fontSize: 16,
                fontWeight: FontWeight.w500,
                letterSpacing: 2.4,
                color: _ivoryCream,
              ),
            ),
          ),
          const SizedBox(height: 22),
          // Görme engelli moda geçiş kısayolunu belirten alt bilgi metni.
          const Text(
            'Görme engelli modu için ekrana uzun bas',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w400,
              letterSpacing: 0.3,
              color: Color.fromARGB(135, 237, 227, 208),
            ),
          ),
          const SizedBox(height: 10),
          // Uygulamanın mevcut sürüm etiketi.
          const Text(
            'Sürüm: Demo v2.22.16',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w400,
              letterSpacing: 0.8,
              color: Color.fromARGB(120, 214, 199, 173),
            ),
          ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}
