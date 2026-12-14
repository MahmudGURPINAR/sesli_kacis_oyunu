import 'package:flutter/material.dart';
import '../data/game_data.dart';
import '../services/audio_service.dart';
import 'game_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  static const Color _antiqueGold = Color(0xFFD4AF37);
  static const Color _ivoryCream = Color(0xFFF3EAD8);
  static const String _welcomeAnnouncement =
      '${GameData.gameTitle}. Görme engelli moduna geçmek için ekrana uzun bas.';

  final AudioService _audioService = AudioService();
  late final AnimationController _fadeController;
  late final Animation<double> _fadeAnimation;
  bool _isBlindMode = false;
  bool _isNavigating = false;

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

  Future<void> _initAudioAndAnnounce() async {
    await _audioService.init();
    if (!mounted || _isNavigating) return;
    await _audioService.speak(_welcomeAnnouncement);
  }

  void _onScreenTap() {
    if (_isNavigating) return;
    if (_isBlindMode) {
      _startGame(isBlindMode: true);
    } else {
      _audioService.speak(_welcomeAnnouncement);
    }
  }

  void _toggleBlindMode() {
    if (_isNavigating) return;
    setState(() {
      _isBlindMode = !_isBlindMode;
    });
    _audioService.playEffect('tap.mp3');
    if (_isBlindMode) {
      _audioService.speak(
        'Görme engelli modu açıldı. Oyuna başlamak için ekranın herhangi bir yerine dokun. '
        'Kapatmak için tekrar uzun bas.',
      );
    } else {
      _audioService.speak('Görme engelli modu kapatıldı.');
    }
  }

  Future<void> _startGame({required bool isBlindMode}) async {
    if (_isNavigating) return;
    _isNavigating = true;

    await _audioService.playEffect('tap.mp3');
    await _audioService.stopSpeaking();
    if (!mounted) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GameScreen(initialBlindMode: isBlindMode),
      ),
    );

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

  @override
  Widget build(BuildContext context) {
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

    return Scaffold(
      backgroundColor: const Color(0xFF0A0A10),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _onScreenTap,
        onLongPress: _toggleBlindMode,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/images/room_bg.png',
              fit: BoxFit.cover,
              alignment: Alignment.center,
              errorBuilder: (context, error, stackTrace) {
                return const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFF171422), Color(0xFF07070C)],
                    ),
                  ),
                );
              },
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0.0, 0.48, 1.0],
                  colors: [
                    Color.fromARGB(115, 8, 8, 14),
                    Color.fromARGB(165, 8, 8, 14),
                    Color.fromARGB(235, 6, 6, 12),
                  ],
                ),
              ),
            ),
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
                            horizontal: 28.0,
                            vertical: 32.0,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              const SizedBox(height: 12),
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

  Widget _buildTitleSection() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.auto_stories_outlined,
          size: 38,
          color: _antiqueGold,
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 36,
              height: 1,
              color: const Color.fromARGB(170, 212, 175, 55),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 10),
              child: Icon(
                Icons.vpn_key_outlined,
                size: 16,
                color: _antiqueGold,
              ),
            ),
            Container(
              width: 36,
              height: 1,
              color: const Color.fromARGB(170, 212, 175, 55),
            ),
          ],
        ),
        const SizedBox(height: 22),
        const Text(
          'GECE YARISI\nKÜTÜPHANESİ',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'serif',
            fontSize: 34,
            fontWeight: FontWeight.w600,
            letterSpacing: 3.8,
            height: 1.25,
            color: _ivoryCream,
            shadows: [
              Shadow(
                color: Color.fromARGB(210, 0, 0, 0),
                blurRadius: 18,
                offset: Offset(0, 4),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'SESLİ KAÇIŞ MACERASI',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            letterSpacing: 3.6,
            color: Color.fromARGB(215, 212, 175, 55),
          ),
        ),
      ],
    );
  }

  Widget _buildActionSection() {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 340),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ElevatedButton(
            onPressed: () => _startGame(isBlindMode: false),
            onLongPress: _toggleBlindMode,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color.fromARGB(210, 24, 19, 15),
              foregroundColor: _ivoryCream,
              shadowColor: const Color.fromARGB(120, 212, 175, 55),
              elevation: 8,
              padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 24),
              side: const BorderSide(color: _antiqueGold, width: 1.4),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text(
              'OYUNA BAŞLA',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                letterSpacing: 2.8,
                color: _ivoryCream,
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.hearing_outlined,
                size: 16,
                color: Color.fromARGB(175, 243, 234, 216),
              ),
              SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Görme engelli modu için ekrana uzun bas',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    letterSpacing: 0.4,
                    color: Color.fromARGB(175, 243, 234, 216),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
