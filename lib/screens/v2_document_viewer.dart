import 'package:flutter/material.dart';

// --- BÖLÜM: ANTİKA BELGE VE KİTAP OKUMA PENCERESİ ---

/// Mektup (Kapanış Notu) ve kitap sayfasını (Kuruluş Kaydı) 9:16 antika kâğıt dokusu üzerinde
/// taşmasız biçimde gösteren diyalog bileşeni.
class V2DocumentViewer extends StatelessWidget {
  // Kâğıt/kitap arka plan görsellerinin doğal 9:16 en-boy oranı.
  static const double _naturalAspectRatio = 9 / 16;
  // Kapatma butonu ve kâğıt üzeri mürekkep/kurşun kalem renk sabitleri.
  static const Color _ivoryCream = Color(0xFFEDE3D0);
  static const Color _inkColor = Color(0xFF23160C);
  static const Color _pencilColor = Color(0xFF473F37);

  // Belge başlığı, ana gövde metni ve arka plan görsel yolu.
  final String title;
  final String body;
  final String bgImagePath;
  // true ise kitap sayfası (sol cilt payı ve eğik kenar notu), false ise mektup kâğıdı düzeni uygulanır.
  final bool isBook;
  // Kitap sayfasının alt sağ köşesine kurşun kalemle basılan opsiyonel kenar notu.
  final String? marginNote;
  // Belge kapatıldığında tıklama sesini tetikleyen geri çağrı.
  final VoidCallback onCloseTap;

  const V2DocumentViewer({
    super.key,
    required this.title,
    required this.body,
    required this.bgImagePath,
    required this.isBook,
    this.marginNote,
    required this.onCloseTap,
  });

  // --- BÖLÜM: DİYALOG AÇMA VE KAPATMA YÖNETİMİ ---

  /// Belgeyi koyu karartmalı arka plan üzerinde yumuşak ölçek + solma animasyonuyla açar.
  static Future<void> show({
    required BuildContext context,
    required String title,
    required String body,
    required String bgImagePath,
    required bool isBook,
    String? marginNote,
    required VoidCallback onCloseTap,
  }) async {
    // Dış dokunuş, geri tuşu veya "Kapat" butonu sonrası kapatma sesinin yalnızca bir kez çalınmasını sağlar.
    bool closeNotified = false;
    void notifyCloseOnce() {
      if (closeNotified) return;
      closeNotified = true;
      onCloseTap();
    }

    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: title,
      barrierColor: const Color.fromARGB(220, 8, 7, 6),
      transitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return V2DocumentViewer(
          title: title,
          body: body,
          bgImagePath: bgImagePath,
          isBook: isBook,
          marginNote: marginNote,
          onCloseTap: notifyCloseOnce,
        );
      },
      transitionBuilder: (dialogContext, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );

    notifyCloseOnce();
  }

  /// Kapatma geri çağrısını çalıştırır ve belge penceresini yığından çıkarır.
  void _handleClose(BuildContext context) {
    onCloseTap();
    Navigator.of(context).pop();
  }

  // --- BÖLÜM: EKRAN YERLEŞİMİ VE KAPATMA BUTONU ---

  @override
  Widget build(BuildContext context) {
    // Dış boşluğa dokunulduğunda diyalogu kapatır; belge kartı ve buton üzerindeki dokunuşlar yutulur.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _handleClose(context),
      child: Material(
        type: MaterialType.transparency,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Ekran genişliğine ve yüksekliğine göre doğal 9:16 oranı koruyarak kart boyutunu hesaplar.
              final double maxAvailW = (constraints.maxWidth - 36).clamp(
                180.0,
                420.0,
              );
              final double maxAvailH = (constraints.maxHeight - 86).clamp(
                240.0,
                760.0,
              );

              double cardWidth = maxAvailW;
              double cardHeight = cardWidth / _naturalAspectRatio;
              if (cardHeight > maxAvailH) {
                cardHeight = maxAvailH;
                cardWidth = cardHeight * _naturalAspectRatio;
              }

              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Belge kâğıdı kartı; üzerine dokunulduğunda dış kapatma tetiklenmez.
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {},
                      child: SizedBox(
                        width: cardWidth,
                        height: cardHeight,
                        child: _buildDocumentCard(context),
                      ),
                    ),
                    const SizedBox(height: 14),
                    // Belgeyi kapatan sade alt "Kapat" butonu.
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {},
                      child: OutlinedButton(
                        onPressed: () => _handleClose(context),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: const Color.fromARGB(
                            185,
                            14,
                            11,
                            9,
                          ),
                          foregroundColor: _ivoryCream,
                          side: const BorderSide(
                            color: Color.fromARGB(125, 194, 158, 90),
                            width: 0.9,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 30,
                            vertical: 10,
                          ),
                          minimumSize: const Size(0, 38),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        child: const Text(
                          'Kapat',
                          style: TextStyle(
                            fontFamily: 'serif',
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 1.8,
                            color: _ivoryCream,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  // --- BÖLÜM: ORANSAL KÂĞIT İÇERİĞİ VE TAŞMASIZ METİN ÖLÇEKLEME ---

  /// 9:16 kâğıt görseli üzerine oransal iç boşluk, TextScaler.noScaling ve FittedBox ile taşmasız metin basar.
  Widget _buildDocumentCard(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: const Color.fromARGB(110, 123, 95, 58),
          width: 0.9,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color.fromARGB(215, 0, 0, 0),
            blurRadius: 28,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(7),
        child: LayoutBuilder(
          builder: (context, boxConstraints) {
            final double w = boxConstraints.maxWidth;
            final double h = boxConstraints.maxHeight;

            // 9:16 görsellerdeki ahşap masa ve cilt payı göz önüne alınarak
            // metni kesinlikle kağıt / sayfa sınırları içinde tutan oransal boşluklar.
            final EdgeInsets contentPadding = isBook
                ? EdgeInsets.fromLTRB(w * 0.15, h * 0.19, w * 0.16, h * 0.19)
                : EdgeInsets.fromLTRB(w * 0.18, h * 0.215, w * 0.18, h * 0.215);

            // İç metin genişliği ve kart yüksekliğine göre oransal yazı boyutları.
            final double innerWidth =
                (w - contentPadding.left - contentPadding.right).clamp(
                  80.0,
                  w,
                );
            final double titleFontSize = (h * 0.032).clamp(15.0, 22.0);
            final double bodyFontSize = (h * 0.0215).clamp(11.5, 15.5);
            final double marginFontSize = (h * 0.0185).clamp(10.5, 13.5);
            final double dividerWidth = (innerWidth * 0.34).clamp(48.0, 84.0);

            return Stack(
              fit: StackFit.expand,
              children: [
                // 9:16 oranlı kutuda kırpma olmadan çizilen antika kâğıt / kitap sayfası dokusu.
                Positioned.fill(
                  child: Image.asset(
                    bgImagePath,
                    fit: BoxFit.fill,
                    alignment: Alignment.center,
                    gaplessPlayback: true,
                    errorBuilder: (context, error, stackTrace) {
                      return _buildParchmentFallback();
                    },
                  ),
                ),
                // Kâğıt üzerindeki koyu mürekkep kontrastını dengeleyen hafif sıcak katman.
                const Positioned.fill(
                  child: IgnorePointer(
                    child: ColoredBox(
                      color: Color.fromARGB(22, 245, 232, 200),
                    ),
                  ),
                ),
                // Sistem yazı ölçeğinden bağımsız ve FittedBox ile kâğıt sınırlarına sığan metin bloğu.
                Positioned.fill(
                  child: Padding(
                    padding: contentPadding,
                    child: MediaQuery(
                      data: MediaQuery.of(
                        context,
                      ).copyWith(textScaler: TextScaler.noScaling),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.center,
                        child: SizedBox(
                          width: innerWidth,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Belge başlığı.
                              Text(
                                title,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'serif',
                                  fontSize: titleFontSize,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.5,
                                  height: 1.2,
                                  color: _inkColor,
                                ),
                              ),
                              SizedBox(height: h * 0.014),
                              // Başlık ile gövde metni arasındaki ince mürekkep çizgisi.
                              Center(
                                child: Container(
                                  width: dividerWidth,
                                  height: 1.0,
                                  color: const Color.fromARGB(
                                    115,
                                    74,
                                    48,
                                    26,
                                  ),
                                ),
                              ),
                              SizedBox(height: h * 0.02),
                              // Belgenin ana gövde metni.
                              Text(
                                body,
                                style: TextStyle(
                                  fontFamily: 'serif',
                                  fontSize: bodyFontSize,
                                  height: 1.48,
                                  color: _inkColor,
                                ),
                              ),
                              // Kitap sayfasında bulunan, hafif eğik kurşun kalem kenar notu.
                              if (marginNote != null &&
                                  marginNote!.isNotEmpty) ...[
                                SizedBox(height: h * 0.028),
                                Padding(
                                  padding: const EdgeInsets.only(
                                    left: 12,
                                    right: 6,
                                  ),
                                  child: Align(
                                    alignment: Alignment.centerRight,
                                    child: Transform.rotate(
                                      angle: -0.022,
                                      child: Container(
                                        padding: const EdgeInsets.only(
                                          top: 6,
                                          left: 6,
                                          right: 2,
                                          bottom: 2,
                                        ),
                                        decoration: const BoxDecoration(
                                          border: Border(
                                            top: BorderSide(
                                              color: Color.fromARGB(
                                                65,
                                                79,
                                                72,
                                                64,
                                              ),
                                              width: 0.8,
                                            ),
                                          ),
                                        ),
                                        child: Text(
                                          marginNote!,
                                          textAlign: TextAlign.right,
                                          style: TextStyle(
                                            fontFamily: 'serif',
                                            fontSize: marginFontSize,
                                            fontStyle: FontStyle.italic,
                                            fontWeight: FontWeight.w500,
                                            height: 1.38,
                                            letterSpacing: 0.15,
                                            color: _pencilColor,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// Kâğıt veya kitap görseli yüklenemediğinde parşömen gradyanlı yedek arka plan üretir.
  Widget _buildParchmentFallback() {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFEBD9B4), Color(0xFFD5BC8E)],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Container(
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: const Color.fromARGB(95, 110, 74, 42),
                width: 1,
              ),
            ),
          ),
          if (isBook)
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 24,
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      Color.fromARGB(105, 58, 36, 18),
                      Color.fromARGB(35, 58, 36, 18),
                      Color.fromARGB(0, 58, 36, 18),
                    ],
                  ),
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(left: 14),
                    width: 1,
                    color: const Color.fromARGB(90, 74, 48, 26),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
