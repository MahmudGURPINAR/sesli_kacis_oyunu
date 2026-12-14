import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import '../services/audio_service.dart';
import '../services/gemini_service.dart';
import 'v2_temp_data.dart';

class _RoomScrollBehavior extends MaterialScrollBehavior {
  const _RoomScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => const {
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.trackpad,
    PointerDeviceKind.stylus,
  };
}

class GameScreen extends StatefulWidget {
  final bool initialBlindMode;

  const GameScreen({super.key, this.initialBlindMode = false});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  static const int _initialPage = 4000;
  static const Color _antiqueGold = Color(0xFFD4AF37);
  static const Color _ivoryCream = Color(0xFFF3EAD8);

  final AudioService _audioService = AudioService();
  final GeminiService _geminiService = GeminiService();
  late final PageController _pageController;

  late bool _isBlindMode;
  int _currentPage = _initialPage;
  int _currentWallIndex = 0;
  bool _isHintLoading = false;
  String? _visualHintBanner;

  V2WallModel get _currentWall => V2TempData.walls[_currentWallIndex];

  @override
  void initState() {
    super.initState();
    _isBlindMode = widget.initialBlindMode;
    _pageController = PageController(initialPage: _initialPage);
    _initAudioAndSpeakIntro();
  }

  Future<void> _initAudioAndSpeakIntro() async {
    await _audioService.init();
    if (!mounted) return;
    await _audioService.speak(
      _isBlindMode ? V2TempData.storyIntroBlind : V2TempData.storyIntroVisual,
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    _audioService.stopSpeaking();
    _audioService.dispose();
    super.dispose();
  }

  String _legacyStepIdForWall(String wallId) {
    switch (wallId) {
      case 'wall_desk':
        return 'obj_1';
      case 'wall_cabinet':
        return 'obj_2';
      case 'wall_painting':
        return 'obj_3';
      case 'wall_door':
        return 'obj_4';
      default:
        return 'obj_1';
    }
  }

  void _onVisualPageChanged(int page) {
    final newIndex = page % V2TempData.walls.length;
    setState(() {
      _currentPage = page;
      _currentWallIndex = newIndex;
    });
    _audioService.playEffect('tap.mp3');
  }

  void _turnVisualWall(int delta) {
    if (!_pageController.hasClients) return;
    _pageController.animateToPage(
      _currentPage + delta,
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
    );
  }

  void _enterBlindModeFromHud() {
    setState(() {
      _isBlindMode = true;
      _visualHintBanner = null;
    });
    _audioService.playEffect('tap.mp3');
    _audioService.speak(
      'Görme engelli modu açıldı. Şu an ${_currentWall.name} önündesin. '
      '${_currentWall.blindDescription}',
    );
  }

  // --- Görme Engelli Modu (360° Siyah Ekran) ---

  void _onBlindSwipe(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    if (velocity.abs() < 100) return;

    final wallCount = V2TempData.walls.length;
    final int delta = velocity < 0 ? 1 : -1;

    setState(() {
      _currentPage += delta;
      _currentWallIndex = (_currentWallIndex + delta + wallCount) % wallCount;
    });
    _audioService.playEffect('tap.mp3');
    _audioService.speak(
      '${_currentWall.name}. ${_currentWall.blindDescription}',
    );
  }

  void _onBlindSingleTap() {
    _audioService.playEffect('tap.mp3');
    _audioService.speak(
      '${_currentWall.name}. ${_currentWall.blindDescription}',
    );
  }

  void _onBlindDoubleTap() {
    _audioService.playEffect('tap.mp3');
    _audioService.speak(
      '${_currentWall.name} yakından inceleme bir sonraki adımda eklenecek.',
    );
  }

  // --- Gemini AI İpucu ---

  Future<void> _requestHint() async {
    if (_isHintLoading) return;

    setState(() {
      _isHintLoading = true;
      if (!_isBlindMode) {
        _visualHintBanner = 'İpucu hazırlanıyor...';
      }
    });
    _audioService.playEffect('tap.mp3');
    if (_isBlindMode) {
      _audioService.speak('İpucu hazırlanıyor, lütfen bekle.');
    }

    try {
      final hint = await _geminiService.getHint(
        currentStepId: _legacyStepIdForWall(_currentWall.id),
        solvedObjectIds: const [],
      );
      if (!mounted) return;
      if (_isBlindMode) {
        _audioService.speak(hint);
      } else {
        setState(() {
          _visualHintBanner = hint;
        });
      }
    } catch (_) {
      if (!mounted) return;
      const errorText = 'İpucu şu an alınamıyor, lütfen tekrar dene.';
      if (_isBlindMode) {
        _audioService.speak(errorText);
      } else {
        setState(() {
          _visualHintBanner = errorText;
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isHintLoading = false);
      }
    }
  }

  IconData _iconForWall(String wallId) {
    switch (wallId) {
      case 'wall_desk':
        return Icons.table_restaurant;
      case 'wall_cabinet':
        return Icons.menu_book;
      case 'wall_painting':
        return Icons.image_outlined;
      case 'wall_door':
        return Icons.door_front_door_outlined;
      default:
        return Icons.explore_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isBlindMode) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragEnd: _onBlindSwipe,
          onTap: _onBlindSingleTap,
          onDoubleTap: _onBlindDoubleTap,
          onLongPress: _requestHint,
          child: const SizedBox.expand(),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: AspectRatio(
          aspectRatio: 9 / 16,
          child: ClipRect(
            child: Stack(
              fit: StackFit.expand,
              children: [
                ScrollConfiguration(
                  behavior: const _RoomScrollBehavior(),
                  child: PageView.builder(
                    controller: _pageController,
                    onPageChanged: _onVisualPageChanged,
                    itemBuilder: (context, pageIndex) {
                      final wallIndex = pageIndex % V2TempData.walls.length;
                      final wall = V2TempData.walls[wallIndex];
                      return _buildAnimatedWallPage(pageIndex, wall);
                    },
                  ),
                ),
                _buildEdgeTurnArrow(isLeft: true),
                _buildEdgeTurnArrow(isLeft: false),
                _buildTopHud(),
                if (_visualHintBanner != null) _buildHintBanner(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAnimatedWallPage(int pageIndex, V2WallModel wall) {
    return AnimatedBuilder(
      animation: _pageController,
      builder: (context, child) {
        double pageOffset;
        if (_pageController.hasClients &&
            _pageController.position.hasContentDimensions) {
          pageOffset =
              (_pageController.page ?? _currentPage.toDouble()) -
              pageIndex.toDouble();
        } else {
          pageOffset = (_currentPage - pageIndex).toDouble();
        }

        final double absOffset = pageOffset.abs().clamp(0.0, 1.0);
        final double scale = 1.0 - (absOffset * 0.06);
        final double rotationY = pageOffset.clamp(-1.0, 1.0) * 0.22;
        final int dimAlpha = (absOffset * 145).round().clamp(0, 155);

        final Matrix4 perspective = Matrix4.identity()
          ..setEntry(3, 2, 0.0012)
          ..rotateY(rotationY);

        return Transform(
          alignment: Alignment.center,
          transform: perspective,
          child: Transform.scale(
            scale: scale,
            child: Stack(
              fit: StackFit.expand,
              children: [
                child!,
                if (dimAlpha > 0)
                  ColoredBox(color: Color.fromARGB(dimAlpha, 4, 4, 8)),
              ],
            ),
          ),
        );
      },
      child: _buildWallScene(wall),
    );
  }

  Widget _buildWallScene(V2WallModel wall) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          wall.v2ImagePath,
          fit: BoxFit.cover,
          alignment: Alignment.center,
          errorBuilder: (context, error, stackTrace) {
            return _buildFallbackWallPreview(wall);
          },
        ),
        const IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                stops: [0.0, 0.14, 0.86, 1.0],
                colors: [
                  Color.fromARGB(135, 4, 4, 8),
                  Color.fromARGB(0, 4, 4, 8),
                  Color.fromARGB(0, 4, 4, 8),
                  Color.fromARGB(135, 4, 4, 8),
                ],
              ),
            ),
          ),
        ),
        const IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.0, 0.2, 0.8, 1.0],
                colors: [
                  Color.fromARGB(140, 6, 6, 10),
                  Color.fromARGB(0, 6, 6, 10),
                  Color.fromARGB(0, 6, 6, 10),
                  Color.fromARGB(170, 6, 6, 10),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFallbackWallPreview(V2WallModel wall) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/images/room_bg.png',
          fit: BoxFit.cover,
          alignment: Alignment.center,
          errorBuilder: (context, error, stackTrace) {
            return const ColoredBox(color: Color(0xFF14121C));
          },
        ),
        const ColoredBox(color: Color.fromARGB(165, 8, 8, 14)),
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32.0),
            child: AspectRatio(
              aspectRatio: 1,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: const Color.fromARGB(140, 212, 175, 55),
                    width: 1.3,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color.fromARGB(190, 0, 0, 0),
                      blurRadius: 28,
                      offset: Offset(0, 12),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18.5),
                  child: Image.asset(
                    wall.fallbackImagePath,
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                    errorBuilder: (context, error, stackTrace) {
                      return DecoratedBox(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF231F2B), Color(0xFF121018)],
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _iconForWall(wall.id),
                              size: 64,
                              color: _antiqueGold,
                            ),
                            const SizedBox(height: 14),
                            Text(
                              wall.name,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w600,
                                color: _ivoryCream,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTopHud() {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.fromARGB(215, 6, 6, 12),
              Color.fromARGB(120, 6, 6, 12),
              Color.fromARGB(0, 6, 6, 12),
            ],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8.0, 6.0, 8.0, 16.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                IconButton(
                  tooltip: 'Ana Menüye Dön',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    size: 20,
                    color: _ivoryCream,
                  ),
                ),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _currentWall.name,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'serif',
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.2,
                          color: _ivoryCream,
                          shadows: [
                            Shadow(
                              color: Color.fromARGB(200, 0, 0, 0),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(V2TempData.walls.length, (
                          index,
                        ) {
                          final bool isActive = index == _currentWallIndex;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            margin: const EdgeInsets.symmetric(horizontal: 3.5),
                            width: isActive ? 18 : 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: isActive
                                  ? _antiqueGold
                                  : const Color.fromARGB(115, 243, 234, 216),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          );
                        }),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'İpucu Al',
                  onPressed: _isHintLoading ? null : _requestHint,
                  icon: _isHintLoading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: _antiqueGold,
                          ),
                        )
                      : const Icon(
                          Icons.lightbulb_outline,
                          size: 22,
                          color: _antiqueGold,
                        ),
                ),
                IconButton(
                  tooltip: 'Görme Engelli Modu',
                  onPressed: _enterBlindModeFromHud,
                  icon: const Icon(
                    Icons.visibility_off_outlined,
                    size: 22,
                    color: _ivoryCream,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEdgeTurnArrow({required bool isLeft}) {
    return Align(
      alignment: isLeft ? Alignment.centerLeft : Alignment.centerRight,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6.0),
        child: Material(
          color: const Color.fromARGB(110, 10, 10, 16),
          shape: const CircleBorder(
            side: BorderSide(color: Color.fromARGB(90, 212, 175, 55), width: 1),
          ),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => _turnVisualWall(isLeft ? -1 : 1),
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Icon(
                isLeft ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
                size: 26,
                color: const Color.fromARGB(215, 243, 234, 216),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHintBanner() {
    return Positioned(
      left: 16,
      right: 16,
      bottom: 24,
      child: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
          decoration: BoxDecoration(
            color: const Color.fromARGB(220, 14, 12, 20),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color.fromARGB(150, 212, 175, 55),
              width: 1.2,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color.fromARGB(180, 0, 0, 0),
                blurRadius: 16,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Icon(
                  Icons.lightbulb_outline,
                  size: 18,
                  color: _antiqueGold,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _visualHintBanner!,
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.45,
                    color: _ivoryCream,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Kapat',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                onPressed: () => setState(() => _visualHintBanner = null),
                icon: const Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: Color.fromARGB(180, 243, 234, 216),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
