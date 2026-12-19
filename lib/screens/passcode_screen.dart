import 'package:flutter/material.dart';
import '../data/v2_game_data.dart';
import '../services/audio_service.dart';

// --- BÖLÜM: ÇELİK KASA ŞİFRE EKRANI WİDGET TANIMI ---

/// Çelik kasanın 4 haneli şifresini (1894) doğrulayan ekran; görsel modda sayısal tuş takımı,
/// görme engelli modda tam siyah ekranlı sesli rakam çarkı sunar.
class PasscodeScreen extends StatefulWidget {
  // GameScreen'den paylaşılan seslendirme ve efekt servisi örneği.
  final AudioService audioService;
  // Görme engelli siyah ekran modunun aktif olup olmadığı.
  final bool isBlindMode;
  // Doğrulanması gereken hedef şifre (örn. '1894').
  final String expectedPasscode;
  // Başlıkta ve sesli anonslarda kullanılan kilitli nesne adı.
  final String objectName;

  const PasscodeScreen({
    super.key,
    required this.audioService,
    required this.isBlindMode,
    required this.expectedPasscode,
    required this.objectName,
  });

  @override
  State<PasscodeScreen> createState() => _PasscodeScreenState();
}

class _PasscodeScreenState extends State<PasscodeScreen> {
  // --- BÖLÜM: RENK SABİTLERİ VE ŞİFRE DURUM DEĞİŞKENLERİ ---

  // Görsel tuş takımı tema renkleri.
  static const Color _bgDark = Color(0xFF0C0A08);
  static const Color _surfaceDark = Color(0xFF16120E);
  static const Color _warmBrass = Color(0xFFC29E5A);
  static const Color _ivoryCream = Color(0xFFEDE3D0);
  static const Color _mutedCrimson = Color(0xFFC96F65);

  // Şu ana kadar girilen rakam haneleri.
  String _enteredCode = '';
  // Görme engelli çarkta aktif olan 0–9 arası seçili rakam.
  int _currentDigit = 0;
  // Görsel modda şifre kutularının altında gösterilen durum/hata metni.
  String _statusMessage = '4 haneli şifreyi gir.';
  // Çift pop çağrısını önlemek için ekran kapanış kilidi.
  bool _isClosing = false;

  // Görsel moddaki 4x3 tuş takımı satır yerleşimi (null: boş sol alt hücre).
  static const List<List<String?>> _visualKeypadRows = [
    ['1', '2', '3'],
    ['4', '5', '6'],
    ['7', '8', '9'],
    [null, '0', 'Sil'],
  ];

  // --- BÖLÜM: YAŞAM DÖNGÜSÜ VE ÇIKIŞ YARDIMCILARI ---

  @override
  void initState() {
    super.initState();
    // Görme engelli modda açılış yönlendirmesini ve ilk hane bilgisini seslendirir.
    if (widget.isBlindMode) {
      widget.audioService.speak(
        '${widget.objectName} şifre ekranı açıldı. 1. hane. '
        'Rakam değiştirmek için sağa veya sola kaydır, seçmek için çift tıkla, '
        'çıkmak için uzun bas. Geri çıkmak için aşağı kaydır. Şu anki rakam 0',
      );
    }
  }

  /// Şifre girilmeden iptal/çıkış yapıldığında üst ekrana false döndürerek kapanır.
  void _exitPasscode() {
    if (_isClosing) return;
    _isClosing = true;
    Navigator.pop(context, false);
  }

  /// Hedef şifre doğrulandığında üst ekrana true döndürerek kasayı açtırır.
  void _succeedPasscode() {
    if (_isClosing) return;
    _isClosing = true;
    Navigator.pop(context, true);
  }

  // --- BÖLÜM: STANDART GÖRSEL MOD ŞİFRE GİRİŞ VE DOĞRULAMA ---

  /// Görsel tuş takımında bir rakama basıldığında haneyi ekler; 4. hanede otomatik doğrulama yapar.
  void _onVisualDigitTap(String digit) {
    if (_enteredCode.length >= widget.expectedPasscode.length) return;

    final updatedCode = '$_enteredCode$digit';

    // 4 haneye ulaşmadıysa rakamı ekler ve mekanik çark sesi çalar.
    if (updatedCode.length < widget.expectedPasscode.length) {
      widget.audioService.playEffect(V2GameData.sfxDialClick);
      setState(() {
        _enteredCode = updatedCode;
        _statusMessage = '4 haneli şifreyi gir.';
      });
      return;
    }

    // 4. hane tamamlandığında beklenen şifre (1894) ile karşılaştırır.
    if (updatedCode == widget.expectedPasscode) {
      _succeedPasscode();
      return;
    }

    // Yanlış şifrede girilen haneleri sıfırlar ve hata geri bildirimi verir.
    setState(() {
      _enteredCode = '';
      _statusMessage = V2GameData.fbSafeWrongCode;
    });
    widget.audioService.playEffect(V2GameData.sfxError);
    widget.audioService.speak(V2GameData.fbSafeWrongCode);
  }

  /// "Sil" tuşuna basıldığında son girilen rakamı kaldırır.
  void _onVisualDeleteTap() {
    widget.audioService.playEffect(V2GameData.sfxDialClick);
    if (_enteredCode.isEmpty) return;

    setState(() {
      _enteredCode = _enteredCode.substring(0, _enteredCode.length - 1);
      _statusMessage = '4 haneli şifreyi gir.';
    });
  }

  /// "İptal" butonuna basıldığında kasadan çıkar.
  void _onVisualCancelTap() {
    _exitPasscode();
  }

  // --- BÖLÜM: GÖRME ENGELLİ MODU SESLİ RAKAM ÇARKI VE JESTLER ---

  /// Yatay kaydırma ile aktif rakamı 0–9 arasında döngüsel değiştirir ve yeni rakamı okur.
  void _onBlindSwipe(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    if (velocity.abs() < 100) return;

    setState(() {
      if (velocity < 0) {
        _currentDigit = (_currentDigit + 1) % 10;
      } else {
        _currentDigit = (_currentDigit - 1 + 10) % 10;
      }
    });
    widget.audioService.playEffect(V2GameData.sfxDialClick);
    widget.audioService.speak('$_currentDigit');
  }

  /// Aşağı kaydırma hareketiyle şifre ekranından çıkış yapar.
  void _onBlindVerticalDragEnd(DragEndDetails details) {
    final double velocity = details.primaryVelocity ?? 0;
    if (velocity > 200) {
      _exitPasscode();
    }
  }

  /// Tek tık ile bulunulan hane sırasını ve mevcut rakamı hatırlatır.
  void _onBlindSingleTap() {
    widget.audioService.playEffect(V2GameData.sfxDialClick);
    widget.audioService.speak(
      '${_enteredCode.length + 1}. hane, şu anki rakam $_currentDigit',
    );
  }

  /// Çift tık ile aktif rakamı onaylar; 4. hanede otomatik şifre kontrolü yapar.
  void _onBlindDoubleTap() {
    final selectedDigit = _currentDigit;
    final updatedCode = '$_enteredCode$selectedDigit';

    if (updatedCode.length < widget.expectedPasscode.length) {
      setState(() {
        _enteredCode = updatedCode;
        _currentDigit = 0;
      });
      widget.audioService.playEffect(V2GameData.sfxDialClick);
      widget.audioService.speak(
        '$selectedDigit seçildi. ${updatedCode.length + 1}. hane, şu anki rakam 0',
      );
      return;
    }

    if (updatedCode == widget.expectedPasscode) {
      _succeedPasscode();
      return;
    }

    // Yanlış şifre durumunda haneleri ve çarkı sıfırlayıp 1. haneye döner.
    setState(() {
      _enteredCode = '';
      _currentDigit = 0;
    });
    widget.audioService.playEffect(V2GameData.sfxError);
    widget.audioService.speak(
      '${V2GameData.fbSafeWrongCode} 1. hane, şu anki rakam 0',
    );
  }

  /// Uzun basma hareketiyle şifre ekranından çıkar.
  void _onBlindLongPress() {
    _exitPasscode();
  }

  // --- BÖLÜM: EKRAN ARAYÜZÜ VE POPSCOPE GERİ TUŞU YÖNETİMİ ---

  @override
  Widget build(BuildContext context) {
    // Görme engelli modda saf siyah jest yüzeyi, görsel modda başlık + 4x3 tuş takımı + İptal butonu çizilir.
    final Widget content = widget.isBlindMode
        ? Scaffold(
            backgroundColor: Colors.black,
            body: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragEnd: _onBlindSwipe,
              onVerticalDragEnd: _onBlindVerticalDragEnd,
              onTap: _onBlindSingleTap,
              onDoubleTap: _onBlindDoubleTap,
              onLongPress: _onBlindLongPress,
              child: const SizedBox.expand(),
            ),
          )
        : Scaffold(
            backgroundColor: _bgDark,
            body: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 380),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24.0,
                      vertical: 20.0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 8),
                        // Nesne başlığı, 4 şifre hane kutusu ve durum mesajı.
                        _buildVisualHeader(),
                        const SizedBox(height: 24),
                        // 0–9 rakamları ve "Sil" tuşundan oluşan 4x3 sayısal ızgara.
                        Expanded(
                          child: Column(
                            children: _visualKeypadRows.map((row) {
                              return Expanded(
                                child: Row(
                                  children: row.map((label) {
                                    return Expanded(
                                      child: _buildVisualKey(label),
                                    );
                                  }).toList(),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        const SizedBox(height: 16),
                        // Şifre ekranından false dönerek çıkan "İptal" butonu.
                        OutlinedButton(
                          onPressed: _onVisualCancelTap,
                          style: OutlinedButton.styleFrom(
                            backgroundColor: _surfaceDark,
                            foregroundColor: _ivoryCream,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            side: const BorderSide(
                              color: Color.fromARGB(105, 194, 158, 90),
                              width: 0.9,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                          child: const Text(
                            'İptal',
                            style: TextStyle(
                              fontFamily: 'serif',
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 1.6,
                              color: _ivoryCream,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );

    // Android sistem geri tuşu veya jestiyle çıkışta kapanış durumunu günceller ve tıklama sesi çalar.
    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          _isClosing = true;
          if (result != true) {
            widget.audioService.playEffect(V2GameData.sfxTap);
          }
        }
      },
      child: content,
    );
  }

  /// Görsel mod üst bölümü: kasa başlığı, 4 haneli şifre kutuları ve durum/hata bilgisi.
  Widget _buildVisualHeader() {
    final codeLength = widget.expectedPasscode.length;
    final bool isWrong = _statusMessage == V2GameData.fbSafeWrongCode;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.objectName,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: 'serif',
            fontSize: 21,
            fontWeight: FontWeight.w500,
            letterSpacing: 1.8,
            color: _ivoryCream,
          ),
        ),
        const SizedBox(height: 10),
        Center(
          child: Container(
            width: 36,
            height: 0.8,
            color: const Color.fromARGB(120, 194, 158, 90),
          ),
        ),
        const SizedBox(height: 20),
        // Girilen haneleri yan yana gösteren 4 kutucuk.
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(codeLength, (index) {
            final hasDigit = index < _enteredCode.length;
            return Container(
              width: 52,
              height: 58,
              margin: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(
                color: _surfaceDark,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: hasDigit
                      ? _warmBrass
                      : const Color.fromARGB(75, 194, 158, 90),
                  width: hasDigit ? 1.3 : 0.9,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                hasDigit ? _enteredCode[index] : '·',
                style: TextStyle(
                  fontFamily: 'serif',
                  fontSize: 25,
                  fontWeight: FontWeight.w600,
                  color: hasDigit
                      ? _ivoryCream
                      : const Color.fromARGB(95, 237, 227, 208),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 14),
        Text(
          _statusMessage,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            letterSpacing: 0.3,
            color: isWrong
                ? _mutedCrimson
                : const Color.fromARGB(155, 237, 227, 208),
          ),
        ),
      ],
    );
  }

  /// Görsel tuş takımındaki tek bir rakam veya "Sil" tuşunu çizer.
  Widget _buildVisualKey(String? label) {
    if (label == null) {
      return const SizedBox.shrink();
    }

    final bool isDelete = label == 'Sil';

    return Padding(
      padding: const EdgeInsets.all(5.0),
      child: Material(
        color: isDelete ? const Color(0xFF1F1312) : _surfaceDark,
        borderRadius: BorderRadius.circular(6),
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          splashColor: const Color.fromARGB(40, 194, 158, 90),
          highlightColor: const Color.fromARGB(25, 194, 158, 90),
          onTap: isDelete ? _onVisualDeleteTap : () => _onVisualDigitTap(label),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: isDelete
                    ? const Color.fromARGB(105, 201, 111, 101)
                    : const Color.fromARGB(68, 194, 158, 90),
                width: 0.9,
              ),
            ),
            alignment: Alignment.center,
            child: isDelete
                ? const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.backspace_outlined,
                        color: _mutedCrimson,
                        size: 18,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Sil',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.6,
                          color: _mutedCrimson,
                        ),
                      ),
                    ],
                  )
                : Text(
                    label,
                    style: const TextStyle(
                      fontFamily: 'serif',
                      fontSize: 26,
                      fontWeight: FontWeight.w500,
                      color: _ivoryCream,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
