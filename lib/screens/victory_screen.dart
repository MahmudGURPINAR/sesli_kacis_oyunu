import 'package:flutter/material.dart';
import '../services/audio_service.dart';

// --- BÖLÜM: ZAFER EKRANI WİDGET TANIMI ---

/// Çıkış kapısı açıldığında gösterilen bitiş ekranı; standart kutlama görünümü ile
/// görme engelli mod bitiş kontrollerini yönetir.
class VictoryScreen extends StatefulWidget {
  // GameScreen'den aktarılan ortak ses servisi örneği.
  final AudioService audioService;
  // Görme engelli siyah ekran modunun aktif olup olmadığı.
  final bool isBlindMode;
  // Kutlama kartında gösterilecek ve açılışta seslendirilecek final metni.
  final String victoryText;
  // Standart görsel modda tam ekran arka plan olarak kullanılacak zafer görseli yolu.
  final String? victoryImagePath;

  const VictoryScreen({
    super.key,
    required this.audioService,
    required this.isBlindMode,
    required this.victoryText,
    this.victoryImagePath,
  });

  @override
  State<VictoryScreen> createState() => _VictoryScreenState();
}

class _VictoryScreenState extends State<VictoryScreen> {
  // --- BÖLÜM: SESLENDİRME METİNLERİ VE BİTİŞ YÖNLENDİRMELERİ ---

  // Görme engelli modda final metninin sonuna eklenen yeniden oynama / menü yönlendirmesi.
  static const String _blindControlsPrompt =
      'Tekrar oynamak için çift tıkla, ana menüye dönmek için uzun bas, '
      'tekrar dinlemek için tek tıkla.';

  /// Aktif moda göre okunacak final metnini döner.
  String get _spokenVictoryText => widget.isBlindMode
      ? '${widget.victoryText} $_blindControlsPrompt'
      : widget.victoryText;

  @override
  void initState() {
    super.initState();
    // Zafer ekranı açıldığında final anlatımını otomatik seslendirir.
    widget.audioService.speak(_spokenVictoryText);
  }

  /// Görme engelli modda tek dokunuşla zafer metnini ve kontrol özetini yeniden okur.
  void _onBlindSingleTap() {
    widget.audioService.playEffect('tap.mp3');
    widget.audioService.speak(_spokenVictoryText);
  }

  /// Oyunu baştan başlatmak üzere GameScreen'e 'restart' sonucunu döndürür.
  void _onRestart() {
    widget.audioService.playEffect('tap.mp3');
    Navigator.pop(context, 'restart');
  }

  /// Ana menüye dönmek üzere GameScreen'e 'home' sonucunu döndürür.
  void _onReturnHome() {
    widget.audioService.playEffect('tap.mp3');
    Navigator.pop(context, 'home');
  }

  // --- BÖLÜM: EKRAN ARAYÜZÜ (GÖRME ENGELLİ VE STANDART GÖRSEL MOD) ---

  @override
  Widget build(BuildContext context) {
    // Görme engelli modda tam siyah ekran üzerinde tek tık, çift tık ve uzun basma jestleri çalışır.
    if (widget.isBlindMode) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _onBlindSingleTap,
          onDoubleTap: _onRestart,
          onLongPress: _onReturnHome,
          child: const SizedBox.expand(),
        ),
      );
    }

    final imagePath = widget.victoryImagePath;

    // Standart görsel zafer ekranı: tam ekran zafer görseli, koyu gradyan, final metni ve eylem butonları.
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Tam ekran zafer arka plan görseli; eksikse koyu gradyan yedeğine düşer.
          if (imagePath != null && imagePath.isNotEmpty)
            Image.asset(
              imagePath,
              fit: BoxFit.cover,
              alignment: Alignment.center,
              gaplessPlayback: true,
              errorBuilder: (context, error, stackTrace) {
                return _buildFallbackBackground();
              },
            )
          else
            _buildFallbackBackground(),
          // Başlık, metin ve butonların net okunması için koyu dikey karartma katmanı.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.0, 0.4, 0.72, 1.0],
                colors: [
                  Color.fromARGB(90, 8, 8, 14),
                  Color.fromARGB(170, 8, 8, 14),
                  Color.fromARGB(225, 8, 8, 14),
                  Color.fromARGB(245, 8, 8, 14),
                ],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Spacer(flex: 2),
                  // Kutlama ikonu ve tebrik başlığı.
                  const Icon(
                    Icons.emoji_events_outlined,
                    size: 56,
                    color: Colors.amber,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Tebrikler! Kaçmayı Başardın',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: Colors.amber,
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Küçük ekranlarda taşmayı önleyen kaydırılabilir final hikâye kartı.
                  Flexible(
                    flex: 4,
                    child: Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: const Color.fromARGB(185, 14, 14, 22),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: SingleChildScrollView(
                        child: Text(
                          widget.victoryText,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 16,
                            height: 1.5,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  // Oyunu sıfırlayarak yeniden başlatan "Tekrar Oyna" butonu.
                  ElevatedButton.icon(
                    onPressed: _onRestart,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: Colors.amber,
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.replay),
                    label: const Text(
                      'Tekrar Oyna',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Başlangıç ekranına dönen "Ana Menüye Dön" butonu.
                  OutlinedButton.icon(
                    onPressed: _onReturnHome,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      backgroundColor: const Color.fromARGB(140, 18, 18, 26),
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white30),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.home_outlined),
                    label: const Text(
                      'Ana Menüye Dön',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Zafer görseli bulunamadığında gösterilen koyu tonlu yedek arka plan.
  Widget _buildFallbackBackground() {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF2D2514), Color(0xFF141418)],
        ),
      ),
    );
  }
}
