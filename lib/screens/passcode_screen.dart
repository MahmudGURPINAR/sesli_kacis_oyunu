import 'package:flutter/material.dart';
import '../data/v2_game_data.dart';
import '../services/audio_service.dart';

class PasscodeScreen extends StatefulWidget {
  final AudioService audioService;
  final bool isBlindMode;
  final String expectedPasscode;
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
  String _enteredCode = '';
  int _currentDigit = 0;
  String _statusMessage = '4 haneli şifreyi gir.';

  static const List<List<String?>> _visualKeypadRows = [
    ['1', '2', '3'],
    ['4', '5', '6'],
    ['7', '8', '9'],
    [null, '0', 'Sil'],
  ];

  @override
  void initState() {
    super.initState();
    if (widget.isBlindMode) {
      widget.audioService.speak(
        '${widget.objectName} şifre ekranı açıldı. 1. hane. '
        'Rakam değiştirmek için sağa veya sola kaydır, seçmek için çift tıkla, '
        'çıkmak için uzun bas. Şu anki rakam 0',
      );
    }
  }

  // --- Standart Görsel Mod (Tek Tık) ---

  void _onVisualDigitTap(String digit) {
    if (_enteredCode.length >= widget.expectedPasscode.length) return;

    final updatedCode = '$_enteredCode$digit';

    if (updatedCode.length < widget.expectedPasscode.length) {
      widget.audioService.playEffect(V2GameData.sfxDialClick);
      setState(() {
        _enteredCode = updatedCode;
        _statusMessage = '4 haneli şifreyi gir.';
      });
      return;
    }

    if (updatedCode == widget.expectedPasscode) {
      Navigator.pop(context, true);
      return;
    }

    setState(() {
      _enteredCode = '';
      _statusMessage = V2GameData.fbSafeWrongCode;
    });
    widget.audioService.playEffect(V2GameData.sfxError);
    widget.audioService.speak(V2GameData.fbSafeWrongCode);
  }

  void _onVisualDeleteTap() {
    widget.audioService.playEffect(V2GameData.sfxDialClick);
    if (_enteredCode.isEmpty) return;

    setState(() {
      _enteredCode = _enteredCode.substring(0, _enteredCode.length - 1);
      _statusMessage = '4 haneli şifreyi gir.';
    });
  }

  void _onVisualCancelTap() {
    Navigator.pop(context, false);
  }

  // --- Görme Engelli Modu (Siyah Ekran / Kaydır + Çift Tık) ---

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

  void _onBlindSingleTap() {
    widget.audioService.playEffect(V2GameData.sfxDialClick);
    widget.audioService.speak(
      '${_enteredCode.length + 1}. hane, şu anki rakam $_currentDigit',
    );
  }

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
      Navigator.pop(context, true);
      return;
    }

    setState(() {
      _enteredCode = '';
      _currentDigit = 0;
    });
    widget.audioService.playEffect(V2GameData.sfxError);
    widget.audioService.speak(
      '${V2GameData.fbSafeWrongCode} 1. hane, şu anki rakam 0',
    );
  }

  void _onBlindLongPress() {
    Navigator.pop(context, false);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isBlindMode) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragEnd: _onBlindSwipe,
          onTap: _onBlindSingleTap,
          onDoubleTap: _onBlindDoubleTap,
          onLongPress: _onBlindLongPress,
          child: const SizedBox.expand(),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF1A1A1A),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildVisualHeader(),
              const SizedBox(height: 20),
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
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _onVisualCancelTap,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  foregroundColor: Colors.white70,
                  side: const BorderSide(color: Colors.white30),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.close, size: 20),
                label: const Text(
                  'İptal',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVisualHeader() {
    final codeLength = widget.expectedPasscode.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${widget.objectName} - Şifre',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.amber,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(codeLength, (index) {
            final hasDigit = index < _enteredCode.length;
            return Container(
              width: 56,
              height: 60,
              margin: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF242424),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: hasDigit ? Colors.amber : Colors.white24,
                  width: 1.5,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                hasDigit ? _enteredCode[index] : '-',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: hasDigit ? Colors.white : Colors.white30,
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.black45,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            _statusMessage,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: _statusMessage == V2GameData.fbSafeWrongCode
                  ? Colors.redAccent
                  : Colors.white70,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildVisualKey(String? label) {
    if (label == null) {
      return const SizedBox.shrink();
    }

    final bool isDelete = label == 'Sil';

    return Padding(
      padding: const EdgeInsets.all(6.0),
      child: Material(
        color: isDelete ? const Color(0xFF352020) : const Color(0xFF262626),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: isDelete ? _onVisualDeleteTap : () => _onVisualDigitTap(label),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isDelete ? Colors.redAccent : Colors.white24,
                width: 1.2,
              ),
            ),
            alignment: Alignment.center,
            child: isDelete
                ? const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.backspace_outlined,
                        color: Colors.redAccent,
                        size: 20,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Sil',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.redAccent,
                        ),
                      ),
                    ],
                  )
                : Text(
                    label,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
