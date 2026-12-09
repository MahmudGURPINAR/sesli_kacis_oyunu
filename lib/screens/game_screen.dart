import 'package:flutter/material.dart';

class GameScreen extends StatefulWidget {
  final bool initialBlindMode;

  const GameScreen({super.key, this.initialBlindMode = false});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late bool _isBlindMode;
  int _currentIndex = 0;
  String _lastFeedback =
      'Odaya hoş geldin. Kaydırarak gez, tek tıkla dinle, çift tıkla etkileşime gir, uzun basarak ipucu al.';

  // TODO(Antigravity): feature/ai-audio-content merge edilince GameData.objects bağlanacak.
  final List<String> _mockObjects = const [
    'Okuma Masası (obj_1)',
    'Camlı Kitap Dolabı (obj_2)',
    'Duvar Kasası (obj_3)',
    'Çıkış Kapısı (obj_4)',
  ];

  @override
  void initState() {
    super.initState();
    _isBlindMode = widget.initialBlindMode;
    // TODO(Antigravity): AudioService.init() ve GameData.storyIntro seslendirmesi bağlanacak.
  }

  void _updateFeedback(String message) {
    setState(() {
      _lastFeedback = message;
    });
    // TODO(Antigravity): AudioService.speak(message) çağrılacak.
  }

  void _onSwipe(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    if (velocity.abs() < 100) return;

    setState(() {
      if (velocity < 0) {
        _currentIndex = (_currentIndex + 1) % _mockObjects.length;
      } else {
        _currentIndex =
            (_currentIndex - 1 + _mockObjects.length) % _mockObjects.length;
      }
    });
    _updateFeedback(
      'Şu an ${_mockObjects[_currentIndex]} üzerindesin. Etkileşim için çift tıkla.',
    );
  }

  void _onSingleTap() {
    // TODO(Antigravity): AudioService.playEffect('tap.mp3') eklenecek.
    _updateFeedback(
      'Seçili nesne: ${_mockObjects[_currentIndex]}. İncelemek için çift tıkla.',
    );
  }

  void _onDoubleTap() {
    // TODO(Antigravity): Zincir kilit kontrolü, obj_3 sesli şifre tuş takımı ve zafer ekranı bağlanacak.
    _updateFeedback('${_mockObjects[_currentIndex]} ile etkileşime geçildi.');
  }

  void _onLongPressHint() {
    // TODO(Antigravity): GeminiService.getHint(...) çağrılacak ve yükleniyor geri bildirimi verilecek.
    _updateFeedback('İpucu hazırlanıyor... (Gemini servisi bağlanacak)');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _isBlindMode ? Colors.black : const Color(0xFF1A1A1A),
      appBar: AppBar(
        backgroundColor: _isBlindMode ? Colors.black : const Color(0xFF1E1E1E),
        elevation: 0,
        title: Text(
          _isBlindMode ? '' : 'Gece Yarısı Kütüphanesi',
          style: const TextStyle(fontSize: 18),
        ),
        actions: [
          IconButton(
            tooltip: _isBlindMode ? 'Normal Moda Dön' : 'Görme Engelli Modu',
            icon: Icon(
              _isBlindMode ? Icons.visibility : Icons.visibility_off,
              color: _isBlindMode ? Colors.white24 : Colors.amber,
            ),
            onPressed: () {
              setState(() => _isBlindMode = !_isBlindMode);
              _updateFeedback(
                _isBlindMode
                    ? 'Görme engelli modu açıldı. Ekran karartıldı.'
                    : 'Standart görsel moda geçildi.',
              );
            },
          ),
        ],
      ),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _onSingleTap,
        onDoubleTap: _onDoubleTap,
        onLongPress: _onLongPressHint,
        onHorizontalDragEnd: _onSwipe,
        child: _isBlindMode ? _buildBlindView() : _buildVisualView(),
      ),
    );
  }

  Widget _buildBlindView() {
    // Görme engelli modunda ekran tamamen karartılır.
    return const SizedBox.expand();
  }

  Widget _buildVisualView() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 220,
            decoration: BoxDecoration(
              color: Colors.white10,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.amber, width: 1.5),
            ),
            child: Center(
              child: Text(
                _mockObjects[_currentIndex],
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.black45,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              _lastFeedback,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Kaydır: Nesne Değiştir • Tek Tık: Dinle • Çift Tık: İşlem • Uzun Bas: İpucu',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Colors.white54),
          ),
        ],
      ),
    );
  }
}