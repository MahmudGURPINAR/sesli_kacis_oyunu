import 'package:flutter/material.dart';
import '../services/audio_service.dart';

class VictoryScreen extends StatefulWidget {
  final AudioService audioService;
  final bool isBlindMode;
  final String victoryText;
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
  static const String _blindControlsPrompt =
      'Tekrar oynamak için çift tıkla, ana menüye dönmek için uzun bas, '
      'tekrar dinlemek için tek tıkla.';

  String get _spokenVictoryText => widget.isBlindMode
      ? '${widget.victoryText} $_blindControlsPrompt'
      : widget.victoryText;

  @override
  void initState() {
    super.initState();
    widget.audioService.speak(_spokenVictoryText);
  }

  void _onBlindSingleTap() {
    widget.audioService.playEffect('tap.mp3');
    widget.audioService.speak(_spokenVictoryText);
  }

  void _onRestart() {
    widget.audioService.playEffect('tap.mp3');
    Navigator.pop(context, 'restart');
  }

  void _onReturnHome() {
    widget.audioService.playEffect('tap.mp3');
    Navigator.pop(context, 'home');
  }

  @override
  Widget build(BuildContext context) {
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

    return Scaffold(
      backgroundColor: const Color(0xFF1A1A1A),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildVictoryArtwork(),
              const SizedBox(height: 24),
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
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.black45,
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
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _onReturnHome,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  foregroundColor: Colors.white70,
                  side: const BorderSide(color: Colors.white30),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.home_outlined),
                label: const Text(
                  'Ana Menüye Dön',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVictoryArtwork() {
    final imagePath = widget.victoryImagePath;

    return Container(
      height: 200,
      decoration: BoxDecoration(
        color: const Color(0xFF222222),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.amber, width: 1.5),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16.5),
        child: imagePath != null && imagePath.isNotEmpty
            ? Image.asset(
                imagePath,
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
                errorBuilder: (context, error, stackTrace) {
                  return _buildFallbackCard();
                },
              )
            : _buildFallbackCard(),
      ),
    );
  }

  Widget _buildFallbackCard() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2D2514), Color(0xFF161616)],
        ),
      ),
      padding: const EdgeInsets.all(20),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.emoji_events_outlined,
            size: 72,
            color: Colors.amber,
          ),
          SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.door_front_door_outlined,
                size: 20,
                color: Colors.greenAccent,
              ),
              SizedBox(width: 8),
              Text(
                'Özgürlüğe Ulaştın!',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
