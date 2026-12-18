import 'package:flutter/material.dart';
import '../data/v2_game_data.dart';
import '../services/audio_service.dart';
import 'game_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  static const Color _bgDark = Color(0xFF0C0A08);
  static const Color _ivoryCream = Color(0xFFEDE3D0);
  static const String _welcomeAnnouncement = V2GameData.homeBlindPrompt;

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

  void _syncBlindModeFromGame(bool isBlindMode) {
    if (!mounted || _isBlindMode == isBlindMode) return;
    setState(() {
      _isBlindMode = isBlindMode;
    });
  }

  Future<void> _startGame({required bool isBlindMode}) async {
    if (_isNavigating) return;
    _isNavigating = true;

    await _audioService.playEffect(V2GameData.sfxTap);
    await _audioService.stopSpeaking();
    if (!mounted) return;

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
      backgroundColor: _bgDark,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _onScreenTap,
        onLongPress: _toggleBlindMode,
        child: Stack(
          fit: StackFit.expand,
          children: [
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

  Widget _buildTitleSection() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 44,
          height: 0.8,
          color: const Color.fromARGB(135, 194, 158, 90),
        ),
        const SizedBox(height: 22),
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
        Container(
          width: 44,
          height: 0.8,
          color: const Color.fromARGB(135, 194, 158, 90),
        ),
        const SizedBox(height: 16),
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

  Widget _buildActionSection() {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 280),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
