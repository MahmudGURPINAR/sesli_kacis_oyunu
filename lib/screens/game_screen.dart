import 'package:flutter/material.dart';
import '../data/game_data.dart';
import '../services/audio_service.dart';

class GameScreen extends StatefulWidget {
  final bool initialBlindMode;

  const GameScreen({super.key, this.initialBlindMode = false});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  final AudioService _audioService = AudioService();
  late bool _isBlindMode;
  int _currentIndex = 0;
  String _lastFeedback = GameData.storyIntro;

  PuzzleObject get _currentObject => GameData.objects[_currentIndex];

  @override
  void initState() {
    super.initState();
    _isBlindMode = widget.initialBlindMode;
    _initAudioAndSpeakIntro();
  }

  Future<void> _initAudioAndSpeakIntro() async {
    await _audioService.init();
    if (!mounted) return;
    await _audioService.speak(GameData.storyIntro);
  }

  @override
  void dispose() {
    _audioService.stopSpeaking();
    _audioService.dispose();
    super.dispose();
  }

  void _updateFeedback(String message) {
    setState(() {
      _lastFeedback = message;
    });
    _audioService.speak(message);
  }

  void _onSwipe(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    if (velocity.abs() < 100) return;

    final objectCount = GameData.objects.length;
    setState(() {
      if (velocity < 0) {
        _currentIndex = (_currentIndex + 1) % objectCount;
      } else {
        _currentIndex = (_currentIndex - 1 + objectCount) % objectCount;
      }
    });
    _audioService.playEffect('tap.mp3');
    _updateFeedback(_currentObject.singleTapText);
  }

  void _onSingleTap() {
    _audioService.playEffect('tap.mp3');
    _updateFeedback(_currentObject.singleTapText);
  }

  void _onDoubleTap() {
    // TODO(Antigravity): Zincir kilit kontrolü, obj_3 sesli şifre tuş takımı ve zafer ekranı sonraki adımlarda bağlanacak.
    _updateFeedback(
      '${_currentObject.name} ile etkileşim özelliği bir sonraki adımda eklenecek.',
    );
  }

  void _onLongPressHint() {
    // TODO(Antigravity): GeminiService.getHint(...) sonraki adımda bağlanacak.
    _updateFeedback(
      '${_currentObject.name} için yapay zekâ ipucu özelliği yakında eklenecek.',
    );
  }

  IconData _iconForObject(String objectId) {
    switch (objectId) {
      case 'obj_1':
        return Icons.table_restaurant;
      case 'obj_2':
        return Icons.menu_book;
      case 'obj_3':
        return Icons.lock_outline;
      case 'obj_4':
        return Icons.door_front_door_outlined;
      default:
        return Icons.search;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _isBlindMode ? Colors.black : const Color(0xFF1A1A1A),
      appBar: AppBar(
        backgroundColor: _isBlindMode ? Colors.black : const Color(0xFF1E1E1E),
        elevation: 0,
        title: Text(
          _isBlindMode ? '' : GameData.gameTitle,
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
    final currentObject = _currentObject;

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${_currentIndex + 1} / ${GameData.objects.length}',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              color: Colors.amber,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            height: 220,
            decoration: BoxDecoration(
              color: const Color(0xFF222222),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.amber, width: 1.5),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14.5),
              child: Image.asset(
                currentObject.imagePath,
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF262626), Color(0xFF161616)],
                      ),
                    ),
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _iconForObject(currentObject.id),
                          size: 64,
                          color: Colors.amber,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          currentObject.name,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 24),
          Flexible(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.black45,
                borderRadius: BorderRadius.circular(12),
              ),
              child: SingleChildScrollView(
                child: Text(
                  _lastFeedback,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 16, height: 1.4),
                ),
              ),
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