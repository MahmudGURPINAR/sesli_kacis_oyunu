import 'package:flutter/material.dart';
import '../data/game_data.dart';
import '../services/audio_service.dart';
import '../services/gemini_service.dart';
import 'passcode_screen.dart';
import 'victory_screen.dart';

class GameScreen extends StatefulWidget {
  final bool initialBlindMode;

  const GameScreen({super.key, this.initialBlindMode = false});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  final AudioService _audioService = AudioService();
  final GeminiService _geminiService = GeminiService();
  final Set<String> _solvedObjectIds = {};
  late bool _isBlindMode;
  bool _isHintLoading = false;
  int _currentIndex = 0;
  String _lastFeedback = GameData.storyIntro;

  PuzzleObject get _currentObject => GameData.objects[_currentIndex];

  bool _isSolved(PuzzleObject obj) => _solvedObjectIds.contains(obj.id);

  bool _isLocked(PuzzleObject obj) =>
      obj.requiredItemId != null &&
      !_solvedObjectIds.contains(obj.requiredItemId);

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

  void _navigateObject(int delta) {
    final objectCount = GameData.objects.length;
    setState(() {
      _currentIndex = (_currentIndex + delta + objectCount) % objectCount;
    });
    _audioService.playEffect('tap.mp3');
    _updateFeedback(_currentObject.singleTapText);
  }

  void _onSwipe(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    if (velocity.abs() < 100) return;

    if (velocity < 0) {
      _navigateObject(1);
    } else {
      _navigateObject(-1);
    }
  }

  void _onSingleTap() {
    _audioService.playEffect('tap.mp3');
    _updateFeedback(_currentObject.singleTapText);
  }

  void _interactWithCurrentObject() {
    final obj = _currentObject;

    if (_solvedObjectIds.contains(obj.id)) {
      _audioService.playEffect('tap.mp3');
      _updateFeedback(obj.alreadySolvedText);
      return;
    }

    if (obj.requiredItemId != null &&
        !_solvedObjectIds.contains(obj.requiredItemId)) {
      _audioService.playEffect('error.mp3');
      _updateFeedback(obj.lockedText);
      return;
    }

    if (obj.passcode != null) {
      _openPasscodeKeypad(obj);
      return;
    }

    setState(() {
      _solvedObjectIds.add(obj.id);
    });

    if (obj.id == GameData.objects.last.id) {
      _audioService.playEffect('door_open.mp3');
      _openVictoryScreen(obj);
      return;
    }

    _audioService.playEffect('success.mp3');
    _updateFeedback(obj.solvedText);
  }

  Future<void> _openVictoryScreen(PuzzleObject obj) async {
    final String victoryText = GameData.victoryMessage.trim().isNotEmpty
        ? GameData.victoryMessage
        : obj.solvedText;

    final String? action = await Navigator.push<String>(
      context,
      MaterialPageRoute<String>(
        builder: (_) => VictoryScreen(
          audioService: _audioService,
          isBlindMode: _isBlindMode,
          victoryText: victoryText,
          victoryImagePath: 'assets/images/victory.png',
        ),
      ),
    );

    if (!mounted) return;

    if (action == 'restart') {
      _resetGame();
    } else {
      Navigator.pop(context);
    }
  }

  void _resetGame() {
    setState(() {
      _solvedObjectIds.clear();
      _currentIndex = 0;
      _isHintLoading = false;
      _lastFeedback = GameData.storyIntro;
    });
    _audioService.speak(GameData.storyIntro);
  }

  Future<void> _openPasscodeKeypad(PuzzleObject obj) async {
    final passcode = obj.passcode;
    if (passcode == null) return;

    final bool? unlocked = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (_) => PasscodeScreen(
          audioService: _audioService,
          isBlindMode: _isBlindMode,
          expectedPasscode: passcode,
          objectName: obj.name,
        ),
      ),
    );

    if (!mounted) return;

    if (unlocked == true) {
      setState(() {
        _solvedObjectIds.add(obj.id);
      });
      _audioService.playEffect('success.mp3');
      _updateFeedback(obj.solvedText);
    } else {
      _updateFeedback('Şifre ekranından çıkıldı. ${obj.name} üzerindesin.');
    }
  }

  Future<void> _requestHint() async {
    if (_isHintLoading) return;

    setState(() {
      _isHintLoading = true;
      _lastFeedback = 'İpucu hazırlanıyor...';
    });
    _audioService.playEffect('tap.mp3');
    _audioService.speak('İpucu hazırlanıyor, lütfen bekle.');

    try {
      final hint = await _geminiService.getHint(
        currentStepId: _currentObject.id,
        solvedObjectIds: _solvedObjectIds.toList(),
      );
      if (!mounted) return;
      _updateFeedback(hint);
    } catch (_) {
      if (!mounted) return;
      _updateFeedback('İpucu şu an alınamıyor, lütfen tekrar dene.');
    } finally {
      if (mounted) {
        setState(() => _isHintLoading = false);
      }
    }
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
          if (!_isBlindMode)
            IconButton(
              tooltip: 'İpucu Al',
              onPressed: _isHintLoading ? null : _requestHint,
              icon: _isHintLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.amber,
                      ),
                    )
                  : const Icon(
                      Icons.lightbulb_outline,
                      color: Colors.amber,
                    ),
            ),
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
        onTap: _isBlindMode ? _onSingleTap : _interactWithCurrentObject,
        onDoubleTap: _isBlindMode ? _interactWithCurrentObject : null,
        onLongPress: _requestHint,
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
    final bool solved = _isSolved(currentObject);
    final bool locked = _isLocked(currentObject);
    final bool needsPasscode = !solved && !locked && currentObject.passcode != null;

    final String statusLabel;
    final Color statusColor;
    final IconData statusIcon;

    if (solved) {
      statusLabel = 'Çözüldü';
      statusColor = Colors.greenAccent;
      statusIcon = Icons.check_circle_outline;
    } else if (locked) {
      statusLabel = 'Kilitli';
      statusColor = Colors.redAccent;
      statusIcon = Icons.lock_outline;
    } else if (needsPasscode) {
      statusLabel = 'Şifre Bekliyor';
      statusColor = Colors.amber;
      statusIcon = Icons.dialpad;
    } else {
      statusLabel = 'İncelenebilir';
      statusColor = Colors.amber;
      statusIcon = Icons.touch_app;
    }

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Nesne: ${_currentIndex + 1} / ${GameData.objects.length}',
                style: const TextStyle(
                  fontSize: 13,
                  color: Colors.white70,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                'İlerleme: ${_solvedObjectIds.length} / ${GameData.objects.length}',
                style: const TextStyle(
                  fontSize: 13,
                  color: Colors.amber,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            height: 220,
            decoration: BoxDecoration(
              color: const Color(0xFF222222),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: statusColor, width: 1.5),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14.5),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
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
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black87,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: statusColor, width: 1),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(statusIcon, size: 14, color: statusColor),
                          const SizedBox(width: 6),
                          Text(
                            statusLabel,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: statusColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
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
            'Kaydır: Nesne Değiştir • Tıkla: Etkileşime Gir • Uzun Bas: İpucu',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Colors.white54),
          ),
        ],
      ),
    );
  }
}