import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import '../data/v2_game_data.dart';
import '../services/audio_service.dart';
import '../services/gemini_service.dart';
import 'passcode_screen.dart';
import 'v2_document_viewer.dart';
import 'victory_screen.dart';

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
  final ValueChanged<bool>? onBlindModeChanged;

  const GameScreen({
    super.key,
    this.initialBlindMode = false,
    this.onBlindModeChanged,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  static const int _initialPage = 4000;
  static const bool _showHotspotGuides = false;
  static const Color _barDark = Color(0xFF0C0A08);
  static const Color _slotDark = Color(0xFF16120E);
  static const Color _warmBrass = Color(0xFFC29E5A);
  static const Color _warmAmber = Color(0xFFD4AD62);
  static const Color _ivoryCream = Color(0xFFEDE3D0);

  final AudioService _audioService = AudioService();
  final GeminiService _geminiService = GeminiService();
  final Set<String> _activeFlags = <String>{};
  final List<String> _inventoryIds = <String>[];
  String? _selectedItemId;
  late PageController _pageController;

  late bool _isBlindMode;
  bool _isZoomedIn = false;
  bool _isDoorOpening = false;
  bool _imagesPrecached = false;
  int _currentPage = _initialPage;
  int _currentWallIndex = 0;
  int _blindHotspotIndex = 0;
  bool _hasHeardBlindZoomHint = false;
  bool _isHintLoading = false;
  String? _visualHintBanner;
  String? _statusBannerText;

  V2Wall get _currentWall => V2GameData.walls[_currentWallIndex];

  List<V2Hotspot> _currentActiveHotspots() =>
      V2GameData.getActiveHotspots(_currentWall.id, _activeFlags);

  int _safeBlindHotspotIndex(List<V2Hotspot> hotspots) {
    if (hotspots.isEmpty) return 0;
    return _blindHotspotIndex.clamp(0, hotspots.length - 1);
  }

  String _formatHotspotIntro(List<V2Hotspot> hotspots) {
    final first = hotspots.first;
    if (hotspots.length == 1) {
      return 'Önünde ${first.name} var. ${first.blindDescription}';
    }
    return 'Önünde ${hotspots.length} öğe var. İlk öğe: ${first.name}. '
        '${first.blindDescription}';
  }

  @override
  void initState() {
    super.initState();
    _isBlindMode = widget.initialBlindMode;
    _pageController = PageController(initialPage: _initialPage);
    _initAudioAndSpeakIntro();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_imagesPrecached) {
      _imagesPrecached = true;
      _precacheV2Assets();
    }
  }

  Future<void> _precacheV2Assets() async {
    const List<String> assetPaths = [
      V2GameData.wallDeskImage,
      V2GameData.wallCabinetImage,
      V2GameData.wallPaintingImage,
      V2GameData.wallDoorImage,
      V2GameData.deskCloseupImage,
      V2GameData.deskLampLiftedImage,
      V2GameData.deskLampEmptyImage,
      V2GameData.cabinetClosedCloseupImage,
      V2GameData.cabinetOpenCloseupImage,
      V2GameData.paintingSafeClosedImage,
      V2GameData.paintingSafeOpenImage,
      V2GameData.paintingSafeEmptyImage,
      V2GameData.doorCloseupImage,
      V2GameData.paperLetterBgPath,
      V2GameData.paperBookBgPath,
      V2GameData.iconBrassKeyPath,
      V2GameData.iconIronKeyPath,
      V2GameData.victoryBgPath,
    ];

    for (final path in assetPaths) {
      if (!mounted) return;
      try {
        await precacheImage(AssetImage(path), context);
      } catch (_) {
        // Görsel bulunamazsa sessizce geç; errorBuilder devreye girer.
      }
    }
  }

  Future<void> _initAudioAndSpeakIntro() async {
    await _audioService.init();
    if (!mounted) return;
    await _audioService.speak(
      _isBlindMode ? V2GameData.storyIntroBlind : V2GameData.storyIntroVisual,
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    _audioService.stopSpeaking();
    _audioService.dispose();
    super.dispose();
  }

  void _onVisualPageChanged(int page) {
    final newIndex = page % V2GameData.walls.length;
    setState(() {
      _currentPage = page;
      _currentWallIndex = newIndex;
      _statusBannerText = null;
    });
    _audioService.playEffect(V2GameData.sfxTap);
  }

  void _turnVisualWall(int delta) {
    if (_isZoomedIn || !_pageController.hasClients) return;
    _pageController.animateToPage(
      _currentPage + delta,
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
    );
  }

  void _enterZoom() {
    if (_isZoomedIn) return;
    _audioService.playEffect(V2GameData.sfxTap);
    setState(() {
      _isZoomedIn = true;
      _visualHintBanner = null;
      _statusBannerText = null;
    });
  }

  void _exitZoom() {
    if (!_isZoomedIn || _isDoorOpening) return;
    _audioService.playEffect(V2GameData.sfxTap);
    setState(() {
      _isZoomedIn = false;
      _statusBannerText = null;
    });
  }

  void _onCloseupVerticalDragEnd(DragEndDetails details) {
    if (_isDoorOpening) return;
    final double velocity = details.primaryVelocity ?? 0;
    if (velocity > 300) {
      _exitZoom();
    }
  }

  void _enterBlindModeFromHud() {
    if (_isDoorOpening) return;
    final hotspots = _currentActiveHotspots();
    final bool keepZoom = _isZoomedIn && hotspots.isNotEmpty;

    setState(() {
      _isBlindMode = true;
      _isZoomedIn = keepZoom;
      _blindHotspotIndex = 0;
      _visualHintBanner = null;
      _statusBannerText = null;
    });
    widget.onBlindModeChanged?.call(true);
    _audioService.playEffect(V2GameData.sfxTap);
    if (keepZoom) {
      _audioService.speak(
        'Görme engelli modu açıldı. ${_currentWall.name} yakın incelemesindesin. '
        '${_formatHotspotIntro(hotspots)}',
      );
    } else {
      _audioService.speak(
        'Görme engelli modu açıldı. Şu an ${_currentWall.name} önündesin. '
        '${V2GameData.getWallBlindDescription(_currentWall.id, _activeFlags)}',
      );
    }
  }

  void _exitBlindMode() {
    _audioService.playEffect(V2GameData.sfxTap);
    _audioService.stopSpeaking();
    _pageController.dispose();
    _pageController = PageController(initialPage: _currentPage);
    setState(() {
      _isBlindMode = false;
      _statusBannerText = null;
      _visualHintBanner = null;
    });
    widget.onBlindModeChanged?.call(false);
  }

  void _showVisualStatus(String message) {
    setState(() {
      _visualHintBanner = null;
      _statusBannerText = message;
    });
  }

  // --- Hotspot Etkileşimleri (Standart Görsel Mod) ---

  Future<void> _onHotspotTapped(V2Hotspot hs) async {
    if (_isDoorOpening) return;
    switch (hs.id) {
      case 'hs_letter':
        setState(() {
          _activeFlags.add(V2GameData.flagLetterRead);
          _statusBannerText = null;
          _visualHintBanner = null;
        });
        _audioService.playEffect(V2GameData.sfxPaper);
        await V2DocumentViewer.show(
          context: context,
          title: V2GameData.letterTitle,
          body: V2GameData.letterBody,
          bgImagePath: V2GameData.paperLetterBgPath,
          isBook: false,
          onCloseTap: () => _audioService.playEffect(V2GameData.sfxTap),
        );
        break;

      case 'hs_lamp':
        if (!_activeFlags.contains(V2GameData.flagLampLifted)) {
          setState(() {
            _activeFlags.add(V2GameData.flagLampLifted);
          });
          _audioService.playEffect(V2GameData.sfxLamp);
          _showVisualStatus(V2GameData.fbLampLiftedVisual);
        } else {
          _audioService.playEffect(V2GameData.sfxTap);
          _showVisualStatus(V2GameData.fbLampAlreadyLifted);
        }
        break;

      case 'hs_brass_key':
        setState(() {
          _activeFlags.add(V2GameData.flagBrassKeyTaken);
          if (!_inventoryIds.contains(V2GameData.itemBrassKey)) {
            _inventoryIds.add(V2GameData.itemBrassKey);
          }
        });
        _audioService.playEffect(V2GameData.sfxPickup);
        _showVisualStatus(V2GameData.fbBrassKeyTakenVisual);
        break;

      case 'hs_cabinet_lock':
        if (_selectedItemId == V2GameData.itemBrassKey) {
          setState(() {
            _activeFlags.add(V2GameData.flagCabinetUnlocked);
            _inventoryIds.remove(V2GameData.itemBrassKey);
            _selectedItemId = null;
          });
          _audioService.playEffect(V2GameData.sfxCabinetOpen);
          _showVisualStatus(V2GameData.fbCabinetUnlockedVisual);
        } else if (_selectedItemId != null) {
          _audioService.playEffect(V2GameData.sfxLocked);
          _showVisualStatus(V2GameData.fbWrongItemSmallLock);
        } else {
          _audioService.playEffect(V2GameData.sfxLocked);
          _showVisualStatus(
            _inventoryIds.isNotEmpty
                ? V2GameData.fbCabinetLockedVisualHint
                : V2GameData.fbCabinetLocked,
          );
        }
        break;

      case 'hs_book':
        setState(() {
          _activeFlags.add(V2GameData.flagBookRead);
          _statusBannerText = null;
          _visualHintBanner = null;
        });
        _audioService.playEffect(V2GameData.sfxPaper);
        await V2DocumentViewer.show(
          context: context,
          title: V2GameData.bookTitle,
          body: V2GameData.bookBody,
          bgImagePath: V2GameData.paperBookBgPath,
          isBook: true,
          marginNote: V2GameData.bookMarginNote,
          onCloseTap: () => _audioService.playEffect(V2GameData.sfxTap),
        );
        break;

      case 'hs_painting':
        setState(() {
          _activeFlags.add(V2GameData.flagPaintingOpened);
        });
        _audioService.playEffect(V2GameData.sfxPaintingOpen);
        _showVisualStatus(V2GameData.fbPaintingOpenedVisual);
        break;

      case 'hs_safe_dial':
        await _openSafePasscode();
        break;

      case 'hs_iron_key':
        setState(() {
          _activeFlags.add(V2GameData.flagIronKeyTaken);
          if (!_inventoryIds.contains(V2GameData.itemIronKey)) {
            _inventoryIds.add(V2GameData.itemIronKey);
          }
        });
        _audioService.playEffect(V2GameData.sfxPickup);
        _showVisualStatus(V2GameData.fbIronKeyTakenVisual);
        break;

      case 'hs_door_lock':
        if (_selectedItemId == V2GameData.itemIronKey) {
          setState(() {
            _activeFlags.add(V2GameData.flagDoorUnlocked);
            _inventoryIds.remove(V2GameData.itemIronKey);
            _selectedItemId = null;
            _isDoorOpening = true;
            _statusBannerText = null;
            _visualHintBanner = null;
          });
          _audioService.playEffect(V2GameData.sfxDoorOpen);
          await Future<void>.delayed(const Duration(milliseconds: 1500));
          if (!mounted) return;
          await _openVictoryScreen(useFadeTransition: true);
        } else if (_selectedItemId != null) {
          _audioService.playEffect(V2GameData.sfxLocked);
          _showVisualStatus(V2GameData.fbWrongItemDoor);
        } else {
          _audioService.playEffect(V2GameData.sfxLocked);
          _showVisualStatus(
            _inventoryIds.isNotEmpty
                ? V2GameData.fbDoorLockedVisualHint
                : V2GameData.fbDoorLocked,
          );
        }
        break;
    }
  }

  Future<void> _openSafePasscode() async {
    final Route<bool> route = _isBlindMode
        ? PageRouteBuilder<bool>(
            opaque: true,
            transitionDuration: Duration.zero,
            reverseTransitionDuration: Duration.zero,
            pageBuilder: (context, animation, secondaryAnimation) {
              return PasscodeScreen(
                audioService: _audioService,
                isBlindMode: true,
                expectedPasscode: V2GameData.safePasscode,
                objectName: 'Çelik Kasa',
              );
            },
          )
        : MaterialPageRoute<bool>(
            builder: (_) => PasscodeScreen(
              audioService: _audioService,
              isBlindMode: false,
              expectedPasscode: V2GameData.safePasscode,
              objectName: 'Çelik Kasa',
            ),
          );

    final bool? unlocked = await Navigator.push<bool>(context, route);

    if (!mounted) return;

    if (unlocked == true) {
      setState(() {
        _activeFlags.add(V2GameData.flagSafeUnlocked);
        _blindHotspotIndex = 0;
      });
      _audioService.playEffect(V2GameData.sfxSafeOpen);
      if (_isBlindMode) {
        _audioService.speak(
          '${V2GameData.fbSafeOpenedBlind} Almak için çift tıkla.',
        );
      } else {
        _showVisualStatus(V2GameData.fbSafeOpenedVisual);
      }
    } else if (_isBlindMode) {
      _audioService.speak(V2GameData.fbSafeExited);
    }
  }

  Future<void> _openVictoryScreen({bool useFadeTransition = false}) async {
    final Route<String> route = _isBlindMode
        ? PageRouteBuilder<String>(
            opaque: true,
            transitionDuration: Duration.zero,
            reverseTransitionDuration: Duration.zero,
            pageBuilder: (context, animation, secondaryAnimation) {
              return VictoryScreen(
                audioService: _audioService,
                isBlindMode: true,
                victoryText: V2GameData.victoryText,
                victoryImagePath: V2GameData.victoryBgPath,
              );
            },
          )
        : useFadeTransition
        ? PageRouteBuilder<String>(
            transitionDuration: const Duration(milliseconds: 500),
            reverseTransitionDuration: const Duration(milliseconds: 350),
            pageBuilder: (context, animation, secondaryAnimation) {
              return VictoryScreen(
                audioService: _audioService,
                isBlindMode: false,
                victoryText: V2GameData.victoryText,
                victoryImagePath: V2GameData.victoryBgPath,
              );
            },
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
                  return FadeTransition(
                    opacity: CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeInOut,
                    ),
                    child: child,
                  );
                },
          )
        : MaterialPageRoute<String>(
            builder: (_) => VictoryScreen(
              audioService: _audioService,
              isBlindMode: false,
              victoryText: V2GameData.victoryText,
              victoryImagePath: V2GameData.victoryBgPath,
            ),
          );

    final String? action = await Navigator.push<String>(context, route);

    if (!mounted) return;

    if (action == 'restart') {
      _resetGame();
    } else {
      widget.onBlindModeChanged?.call(_isBlindMode);
      Navigator.pop(context);
    }
  }

  void _resetGame() {
    setState(() {
      _activeFlags.clear();
      _inventoryIds.clear();
      _selectedItemId = null;
      _isZoomedIn = false;
      _isDoorOpening = false;
      _blindHotspotIndex = 0;
      _hasHeardBlindZoomHint = false;
      _isHintLoading = false;
      _statusBannerText = null;
      _visualHintBanner = null;
      _currentPage = _initialPage;
      _currentWallIndex = 0;
    });
    if (!_isBlindMode && _pageController.hasClients) {
      _pageController.jumpToPage(_initialPage);
    }
    _audioService.speak(
      _isBlindMode ? V2GameData.storyIntroBlind : V2GameData.storyIntroVisual,
    );
  }

  void _onInventorySlotTap(V2Item item) {
    if (_isDoorOpening) return;
    _audioService.playEffect(V2GameData.sfxTap);
    setState(() {
      _selectedItemId = _selectedItemId == item.id ? null : item.id;
    });
  }

  // --- Görme Engelli Modu (Çok Katmanlı 360° Siyah Ekran) ---

  void _onBlindVerticalDragEnd(DragEndDetails details) {
    final double? velocity = details.primaryVelocity;
    if (velocity == null) return;

    if (velocity < -300) {
      _cycleBlindInventory();
      return;
    }

    if (velocity > 300) {
      if (_isZoomedIn) {
        setState(() {
          _isZoomedIn = false;
          _blindHotspotIndex = 0;
        });
        _audioService.playEffect(V2GameData.sfxTap);
        _audioService.speak('Odaya döndün. ${_currentWall.name} önündesin.');
      } else {
        _audioService.playEffect(V2GameData.sfxTap);
        _audioService.speak(
          'Zaten oda görünümündesin. İncelemek için çift tıkla, '
          'cebindeki eşyalar için yukarı kaydır.',
        );
      }
    }
  }

  void _cycleBlindInventory() {
    _audioService.playEffect(V2GameData.sfxTap);
    if (_inventoryIds.isEmpty) {
      _audioService.speak(V2GameData.fbPocketEmpty);
      return;
    }

    final int currentIdx = _selectedItemId == null
        ? -1
        : _inventoryIds.indexOf(_selectedItemId!);
    final int nextIdx = (currentIdx + 1) % _inventoryIds.length;
    final String nextId = _inventoryIds[nextIdx];

    setState(() {
      _selectedItemId = nextId;
    });

    final V2Item? item = V2GameData.getItemById(nextId);
    final String itemName = item?.name ?? nextId;
    final String extraPrompt = _inventoryIds.length > 1
        ? ' Diğer eşya için tekrar yukarı kaydır.'
        : '';
    _audioService.speak('Cebinden seçtin: $itemName.$extraPrompt');
  }

  void _onBlindSwipe(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    if (velocity.abs() < 100) return;

    final int delta = velocity < 0 ? 1 : -1;

    if (_isZoomedIn) {
      final hotspots = _currentActiveHotspots();
      _audioService.stopSpeaking();
      _audioService.playEffect(V2GameData.sfxTap);
      if (hotspots.isEmpty) return;

      final int currentSafe = _safeBlindHotspotIndex(hotspots);
      setState(() {
        _blindHotspotIndex =
            (currentSafe + delta + hotspots.length) % hotspots.length;
      });
      return;
    }

    final wallCount = V2GameData.walls.length;
    setState(() {
      _currentPage += delta;
      _currentWallIndex = (_currentWallIndex + delta + wallCount) % wallCount;
    });
    _audioService.stopSpeaking();
    _audioService.playEffect(V2GameData.sfxTap);
  }

  void _onBlindSingleTap() {
    _audioService.playEffect(V2GameData.sfxTap);
    if (_isZoomedIn) {
      final hotspots = _currentActiveHotspots();
      if (hotspots.isEmpty) {
        _audioService.speak(V2GameData.fbNothingLeft);
        return;
      }
      final int safeIdx = _safeBlindHotspotIndex(hotspots);
      if (safeIdx != _blindHotspotIndex) {
        setState(() => _blindHotspotIndex = safeIdx);
      }
      final hs = hotspots[safeIdx];
      _audioService.speak('${hs.name}. ${hs.blindDescription}');
      return;
    }

    _audioService.speak(
      '${_currentWall.name}. '
      '${V2GameData.getWallBlindDescription(_currentWall.id, _activeFlags)}',
    );
  }

  Future<void> _onBlindDoubleTap() async {
    final hotspots = _currentActiveHotspots();

    if (!_isZoomedIn) {
      if (hotspots.isEmpty) {
        _audioService.playEffect(V2GameData.sfxTap);
        _audioService.speak(V2GameData.fbNothingLeft);
        return;
      }

      final bool showFirstTimeHint = !_hasHeardBlindZoomHint;
      setState(() {
        _isZoomedIn = true;
        _blindHotspotIndex = 0;
        _hasHeardBlindZoomHint = true;
      });
      _audioService.playEffect(V2GameData.sfxTap);

      final String hintSuffix = showFirstTimeHint
          ? ' Öğeler arasında sağa sola kaydır, etkileşim için çift tıkla, '
                'odaya dönmek için aşağı kaydır.'
          : '';
      _audioService.speak(
        '${_currentWall.name} yakından inceleniyor. '
        '${_formatHotspotIntro(hotspots)}$hintSuffix',
      );
      return;
    }

    if (hotspots.isEmpty) {
      _audioService.playEffect(V2GameData.sfxTap);
      _audioService.speak(V2GameData.fbNothingLeft);
      return;
    }

    final int safeIdx = _safeBlindHotspotIndex(hotspots);
    if (safeIdx != _blindHotspotIndex) {
      setState(() => _blindHotspotIndex = safeIdx);
    }
    await _onBlindHotspotInteract(hotspots[safeIdx]);
  }

  Future<void> _onBlindHotspotInteract(V2Hotspot hs) async {
    switch (hs.id) {
      case 'hs_letter':
        setState(() {
          _activeFlags.add(V2GameData.flagLetterRead);
        });
        _audioService.playEffect(V2GameData.sfxPaper);
        _audioService.speak(
          '${V2GameData.letterTitle}. ${V2GameData.letterBodyBlind}',
        );
        break;

      case 'hs_lamp':
        if (!_activeFlags.contains(V2GameData.flagLampLifted)) {
          setState(() {
            _activeFlags.add(V2GameData.flagLampLifted);
          });
          _audioService.playEffect(V2GameData.sfxLamp);
          _audioService.speak(V2GameData.fbLampLiftedBlind);
        } else {
          _audioService.playEffect(V2GameData.sfxTap);
          _audioService.speak(V2GameData.fbLampAlreadyLifted);
        }
        break;

      case 'hs_brass_key':
        setState(() {
          _activeFlags.add(V2GameData.flagBrassKeyTaken);
          if (!_inventoryIds.contains(V2GameData.itemBrassKey)) {
            _inventoryIds.add(V2GameData.itemBrassKey);
          }
          final updated = _currentActiveHotspots();
          _blindHotspotIndex = _safeBlindHotspotIndex(updated);
        });
        _audioService.playEffect(V2GameData.sfxPickup);
        _audioService.speak(V2GameData.fbBrassKeyTakenBlind);
        break;

      case 'hs_cabinet_lock':
        if (_selectedItemId == V2GameData.itemBrassKey) {
          setState(() {
            _activeFlags.add(V2GameData.flagCabinetUnlocked);
            _inventoryIds.remove(V2GameData.itemBrassKey);
            _selectedItemId = null;
            _blindHotspotIndex = 0;
          });
          _audioService.playEffect(V2GameData.sfxCabinetOpen);
          _audioService.speak(V2GameData.fbCabinetUnlockedBlind);
        } else if (_selectedItemId != null) {
          _audioService.playEffect(V2GameData.sfxLocked);
          _audioService.speak(
            '${V2GameData.fbWrongItemSmallLock} '
            'Başka eşya seçmek için yukarı kaydırabilirsin.',
          );
        } else if (_inventoryIds.isNotEmpty) {
          _audioService.playEffect(V2GameData.sfxLocked);
          _audioService.speak(V2GameData.fbCabinetLockedBlindHint);
        } else {
          _audioService.playEffect(V2GameData.sfxLocked);
          _audioService.speak(V2GameData.fbCabinetLocked);
        }
        break;

      case 'hs_book':
        setState(() {
          _activeFlags.add(V2GameData.flagBookRead);
        });
        _audioService.playEffect(V2GameData.sfxPaper);
        _audioService.speak(
          '${V2GameData.bookTitle}. ${V2GameData.bookBodyBlind}',
        );
        break;

      case 'hs_painting':
        setState(() {
          _activeFlags.add(V2GameData.flagPaintingOpened);
          _blindHotspotIndex = 0;
        });
        _audioService.playEffect(V2GameData.sfxPaintingOpen);
        _audioService.speak(V2GameData.fbPaintingOpenedBlind);
        break;

      case 'hs_safe_dial':
        await _openSafePasscode();
        break;

      case 'hs_iron_key':
        setState(() {
          _activeFlags.add(V2GameData.flagIronKeyTaken);
          if (!_inventoryIds.contains(V2GameData.itemIronKey)) {
            _inventoryIds.add(V2GameData.itemIronKey);
          }
          _isZoomedIn = false;
          _blindHotspotIndex = 0;
        });
        _audioService.playEffect(V2GameData.sfxPickup);
        _audioService.speak(V2GameData.fbIronKeyTakenBlind);
        break;

      case 'hs_door_lock':
        if (_selectedItemId == V2GameData.itemIronKey) {
          setState(() {
            _activeFlags.add(V2GameData.flagDoorUnlocked);
            _inventoryIds.remove(V2GameData.itemIronKey);
            _selectedItemId = null;
          });
          _audioService.playEffect(V2GameData.sfxDoorOpen);
          await _openVictoryScreen();
        } else if (_selectedItemId != null) {
          _audioService.playEffect(V2GameData.sfxLocked);
          _audioService.speak(V2GameData.fbWrongItemDoor);
        } else if (_inventoryIds.isNotEmpty) {
          _audioService.playEffect(V2GameData.sfxLocked);
          _audioService.speak(V2GameData.fbDoorLockedBlindHint);
        } else {
          _audioService.playEffect(V2GameData.sfxLocked);
          _audioService.speak(V2GameData.fbDoorLocked);
        }
        break;
    }
  }

  // --- Gemini V2 İpucu ---

  Future<void> _requestHint() async {
    if (_isHintLoading || _isDoorOpening) return;

    setState(() {
      _isHintLoading = true;
      if (!_isBlindMode) {
        _statusBannerText = null;
        _visualHintBanner = V2GameData.fbHintLoading;
      }
    });
    _audioService.playEffect(V2GameData.sfxTap);
    if (_isBlindMode) {
      _audioService.speak(V2GameData.fbHintLoading);
    }

    try {
      final hint = await _geminiService.getV2Hint(
        currentWallId: _currentWall.id,
        isZoomedIn: _isZoomedIn,
        activeFlags: _activeFlags.toList(),
        inventoryIds: List<String>.from(_inventoryIds),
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
      case V2GameData.wallDesk:
        return Icons.table_restaurant;
      case V2GameData.wallCabinet:
        return Icons.menu_book;
      case V2GameData.wallPainting:
        return Icons.image_outlined;
      case V2GameData.wallDoor:
        return Icons.door_front_door_outlined;
      default:
        return Icons.explore_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final Widget screen = _isBlindMode
        ? _buildBlindView()
        : Scaffold(
            backgroundColor: _barDark,
            body: Stack(
              fit: StackFit.expand,
              children: [
                SafeArea(
                  child: Column(
                    children: [
                      _buildTopBar(),
                      Expanded(child: _buildStageArea()),
                      _buildBottomBar(),
                    ],
                  ),
                ),
                _buildDoorOpeningOverlay(),
              ],
            ),
          );

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          widget.onBlindModeChanged?.call(_isBlindMode);
        }
      },
      child: screen,
    );
  }

  Widget _buildDoorOpeningOverlay() {
    return Positioned.fill(
      child: IgnorePointer(
        ignoring: !_isDoorOpening,
        child: AnimatedOpacity(
          opacity: _isDoorOpening ? 1.0 : 0.0,
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeInOut,
          child: ColoredBox(
            color: Colors.black,
            child: AnimatedScale(
              scale: _isDoorOpening ? 1.05 : 1.0,
              duration: const Duration(milliseconds: 1400),
              curve: Curves.easeInOut,
              child: Image.asset(
                V2GameData.victoryBgPath,
                fit: BoxFit.cover,
                alignment: Alignment.center,
                gaplessPlayback: true,
                errorBuilder: (context, error, stackTrace) {
                  return const ColoredBox(color: Colors.black);
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStageArea() {
    return Container(
      color: Colors.black,
      alignment: Alignment.center,
      child: AspectRatio(
        aspectRatio: 9 / 16,
        child: ClipRect(
          child: Stack(
            fit: StackFit.expand,
            children: [
              IgnorePointer(
                ignoring: _isZoomedIn,
                child: ScrollConfiguration(
                  behavior: const _RoomScrollBehavior(),
                  child: PageView.builder(
                    controller: _pageController,
                    physics: _isZoomedIn
                        ? const NeverScrollableScrollPhysics()
                        : null,
                    onPageChanged: _onVisualPageChanged,
                    itemBuilder: (context, pageIndex) {
                      final wallIndex = pageIndex % V2GameData.walls.length;
                      final wall = V2GameData.walls[wallIndex];
                      return _buildAnimatedWallPage(pageIndex, wall);
                    },
                  ),
                ),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) {
                  return FadeTransition(
                    opacity: animation,
                    child: ScaleTransition(
                      scale: Tween<double>(
                        begin: 0.96,
                        end: 1.0,
                      ).animate(animation),
                      child: child,
                    ),
                  );
                },
                child: _isZoomedIn
                    ? _buildCloseupScene(_currentWall)
                    : const SizedBox.shrink(key: ValueKey('room_mode')),
              ),
              if (!_isZoomedIn && !_isDoorOpening)
                _buildEdgeTurnArrow(isLeft: true),
              if (!_isZoomedIn && !_isDoorOpening)
                _buildEdgeTurnArrow(isLeft: false),
              if (!_isDoorOpening &&
                  (_statusBannerText != null || _visualHintBanner != null))
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 12,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_statusBannerText != null) _buildStatusBannerCard(),
                      if (_statusBannerText != null &&
                          _visualHintBanner != null)
                        const SizedBox(height: 8),
                      if (_visualHintBanner != null) _buildHintBannerCard(),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBlindView() {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragEnd: _onBlindSwipe,
            onVerticalDragEnd: _onBlindVerticalDragEnd,
            onTap: _onBlindSingleTap,
            onDoubleTap: _onBlindDoubleTap,
            onLongPress: _requestHint,
            child: const SizedBox.expand(),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: IconButton(
                  tooltip: 'Görsel Moda Dön',
                  onPressed: _exitBlindMode,
                  icon: const Icon(
                    Icons.visibility_outlined,
                    size: 22,
                    color: Color.fromARGB(140, 210, 210, 210),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnimatedWallPage(int pageIndex, V2Wall wall) {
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

  Widget _buildWallScene(V2Wall wall) {
    final V2Hotspot? wallHotspot = V2GameData.getWallHotspot(wall.id);

    return LayoutBuilder(
      builder: (context, constraints) {
        final double w = constraints.maxWidth;
        final double h = constraints.maxHeight;

        return Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              wall.wallImagePath,
              fit: BoxFit.cover,
              alignment: Alignment.center,
              gaplessPlayback: true,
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
                    stops: [0.0, 0.12, 0.88, 1.0],
                    colors: [
                      Color.fromARGB(90, 4, 4, 6),
                      Color.fromARGB(0, 4, 4, 6),
                      Color.fromARGB(0, 4, 4, 6),
                      Color.fromARGB(90, 4, 4, 6),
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
                    stops: [0.0, 0.12, 0.88, 1.0],
                    colors: [
                      Color.fromARGB(65, 6, 5, 4),
                      Color.fromARGB(0, 6, 5, 4),
                      Color.fromARGB(0, 6, 5, 4),
                      Color.fromARGB(75, 6, 5, 4),
                    ],
                  ),
                ),
              ),
            ),
            if (wallHotspot != null)
              Positioned(
                left: w * wallHotspot.x,
                top: h * wallHotspot.y,
                width: w * wallHotspot.width,
                height: h * wallHotspot.height,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: wall.id == _currentWall.id ? _enterZoom : null,
                  child: _showHotspotGuides
                      ? _buildHotspotGuide(wallHotspot)
                      : const SizedBox.expand(),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildCloseupScene(V2Wall wall) {
    final String displayedImagePath = V2GameData.getCloseupImagePath(
      wall.id,
      _activeFlags,
    );
    final String stateLabel = V2GameData.getCloseupStateLabel(
      wall.id,
      _activeFlags,
    );
    final List<V2Hotspot> hotspots = V2GameData.getActiveHotspots(
      wall.id,
      _activeFlags,
    );

    return KeyedSubtree(
      key: ValueKey('closeup_${wall.id}'),
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onVerticalDragEnd: _isDoorOpening ? null : _onCloseupVerticalDragEnd,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final double w = constraints.maxWidth;
            final double h = constraints.maxHeight;

            return Stack(
              fit: StackFit.expand,
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 350),
                  switchInCurve: Curves.easeOut,
                  switchOutCurve: Curves.easeIn,
                  layoutBuilder: (currentChild, previousChildren) {
                    return Stack(
                      fit: StackFit.expand,
                      alignment: Alignment.center,
                      children: [
                        ...previousChildren,
                        if (currentChild != null) currentChild,
                      ],
                    );
                  },
                  transitionBuilder: (child, animation) {
                    if (child.key == ValueKey<String>(displayedImagePath)) {
                      return FadeTransition(opacity: animation, child: child);
                    }
                    return child;
                  },
                  child: SizedBox.expand(
                    key: ValueKey<String>(displayedImagePath),
                    child: Image.asset(
                      displayedImagePath,
                      fit: BoxFit.cover,
                      alignment: Alignment.center,
                      gaplessPlayback: true,
                      errorBuilder: (context, error, stackTrace) {
                        return _buildFallbackCloseupPreview(wall, stateLabel);
                      },
                    ),
                  ),
                ),
                const IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: [0.0, 0.12, 0.88, 1.0],
                        colors: [
                          Color.fromARGB(60, 6, 5, 4),
                          Color.fromARGB(0, 6, 5, 4),
                          Color.fromARGB(0, 6, 5, 4),
                          Color.fromARGB(75, 6, 5, 4),
                        ],
                      ),
                    ),
                  ),
                ),
                if (!_isDoorOpening)
                  for (final hs in hotspots)
                    Positioned(
                      left: w * hs.x,
                      top: h * hs.y,
                      width: w * hs.width,
                      height: h * hs.height,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _onHotspotTapped(hs),
                        child: _showHotspotGuides
                            ? _buildHotspotGuide(hs)
                            : const SizedBox.expand(),
                      ),
                    ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildFallbackCloseupPreview(V2Wall wall, String stateLabel) {
    return Stack(
      fit: StackFit.expand,
      children: [
        _buildFallbackWallPreview(wall),
        Positioned(
          top: 16,
          left: 16,
          right: 16,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: const Color.fromARGB(210, 14, 11, 9),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: const Color.fromARGB(140, 194, 158, 90),
                  width: 0.9,
                ),
              ),
              child: Text(
                stateLabel,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.6,
                  color: _warmBrass,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHotspotGuide(V2Hotspot hs) {
    return Container(
      decoration: BoxDecoration(
        color: const Color.fromARGB(48, 194, 158, 90),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: const Color.fromARGB(180, 194, 158, 90),
          width: 1.2,
        ),
      ),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: const Color.fromARGB(200, 12, 10, 8),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          hs.name,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: _ivoryCream,
          ),
        ),
      ),
    );
  }

  Widget _buildFallbackWallPreview(V2Wall wall) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          V2GameData.homeBgPath,
          fit: BoxFit.cover,
          alignment: Alignment.center,
          gaplessPlayback: true,
          errorBuilder: (context, error, stackTrace) {
            return const ColoredBox(color: Color(0xFF14110E));
          },
        ),
        const ColoredBox(color: Color.fromARGB(165, 8, 7, 6)),
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32.0),
            child: AspectRatio(
              aspectRatio: 1,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: const Color.fromARGB(120, 194, 158, 90),
                    width: 1.0,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color.fromARGB(190, 0, 0, 0),
                      blurRadius: 24,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(7),
                  child: Image.asset(
                    wall.fallbackImagePath,
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                    gaplessPlayback: true,
                    errorBuilder: (context, error, stackTrace) {
                      return DecoratedBox(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF1E1A15), Color(0xFF100D0B)],
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _iconForWall(wall.id),
                              size: 58,
                              color: _warmBrass,
                            ),
                            const SizedBox(height: 14),
                            Text(
                              wall.name,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontFamily: 'serif',
                                fontSize: 19,
                                fontWeight: FontWeight.w500,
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

  Widget _buildTopBar() {
    return Container(
      height: 54,
      decoration: const BoxDecoration(
        color: _barDark,
        border: Border(
          bottom: BorderSide(
            color: Color.fromARGB(90, 162, 130, 74),
            width: 0.5,
          ),
        ),
      ),
      child: IgnorePointer(
        ignoring: _isDoorOpening,
        child: AnimatedOpacity(
          opacity: _isDoorOpening ? 0.0 : 1.0,
          duration: const Duration(milliseconds: 320),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (!_isZoomedIn)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      tooltip: 'Ana Menüye Dön',
                      onPressed: () {
                        widget.onBlindModeChanged?.call(_isBlindMode);
                        Navigator.pop(context);
                      },
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 18,
                        color: Color.fromARGB(215, 237, 227, 208),
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 88.0),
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
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 1.3,
                          color: _ivoryCream,
                        ),
                      ),
                      const SizedBox(height: 5),
                      if (!_isZoomedIn)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(V2GameData.walls.length, (
                            index,
                          ) {
                            final bool isActive = index == _currentWallIndex;
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              margin: const EdgeInsets.symmetric(
                                horizontal: 3.0,
                              ),
                              width: isActive ? 16 : 6,
                              height: 2.2,
                              decoration: BoxDecoration(
                                color: isActive
                                    ? _warmBrass
                                    : const Color.fromARGB(68, 237, 227, 208),
                                borderRadius: BorderRadius.circular(1.5),
                              ),
                            );
                          }),
                        )
                      else
                        const Text(
                          'YAKIN İNCELEME',
                          style: TextStyle(
                            fontSize: 9.5,
                            letterSpacing: 2.0,
                            color: Color.fromARGB(165, 194, 158, 90),
                          ),
                        ),
                    ],
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'İpucu Al',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 40,
                          minHeight: 40,
                        ),
                        onPressed: _isHintLoading ? null : _requestHint,
                        icon: _isHintLoading
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 1.8,
                                  color: _warmBrass,
                                ),
                              )
                            : const Icon(
                                Icons.lightbulb_outline,
                                size: 20,
                                color: _warmBrass,
                              ),
                      ),
                      IconButton(
                        tooltip: 'Görme Engelli Modu',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 40,
                          minHeight: 40,
                        ),
                        onPressed: _enterBlindModeFromHud,
                        icon: const Icon(
                          Icons.visibility_off_outlined,
                          size: 20,
                          color: Color.fromARGB(200, 237, 227, 208),
                        ),
                      ),
                    ],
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
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _turnVisualWall(isLeft ? -1 : 1),
        child: SizedBox(
          width: 40,
          height: 76,
          child: Center(
            child: Icon(
              isLeft ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
              size: 30,
              color: const Color.fromARGB(195, 237, 227, 208),
              shadows: const [
                Shadow(color: Color.fromARGB(210, 0, 0, 0), blurRadius: 10),
                Shadow(color: Color.fromARGB(150, 0, 0, 0), blurRadius: 3),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomBar() {
    final V2Item? selectedItem = _selectedItemId == null
        ? null
        : V2GameData.getItemById(_selectedItemId!);

    return Container(
      height: 76,
      decoration: const BoxDecoration(
        color: _barDark,
        border: Border(
          top: BorderSide(color: Color.fromARGB(90, 162, 130, 74), width: 0.5),
        ),
      ),
      child: IgnorePointer(
        ignoring: _isDoorOpening,
        child: AnimatedOpacity(
          opacity: _isDoorOpening ? 0.0 : 1.0,
          duration: const Duration(milliseconds: 320),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (_isZoomedIn) ...[
                        _buildReturnToRoomButton(),
                        const SizedBox(width: 12),
                      ],
                      ...List.generate(4, (slotIndex) {
                        final V2Item? item = slotIndex < _inventoryIds.length
                            ? V2GameData.getItemById(_inventoryIds[slotIndex])
                            : null;
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4.5),
                          child: _buildInventorySlot(item),
                        );
                      }),
                    ],
                  ),
                ),
                if (selectedItem != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4.0),
                    child: Text(
                      'Seçili: ${selectedItem.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.4,
                        color: _warmAmber,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInventorySlot(V2Item? item) {
    final bool isSelected = item != null && _selectedItemId == item.id;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: item == null ? null : () => _onInventorySlotTap(item),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: isSelected
              ? const Color.fromARGB(45, 212, 173, 98)
              : item != null
              ? _slotDark
              : const Color(0xFF120F0C),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: isSelected
                ? _warmAmber
                : item != null
                ? const Color.fromARGB(115, 194, 158, 90)
                : const Color.fromARGB(48, 194, 158, 90),
            width: isSelected ? 1.5 : 1.0,
          ),
          boxShadow: isSelected
              ? const [
                  BoxShadow(
                    color: Color.fromARGB(55, 212, 173, 98),
                    blurRadius: 6,
                  ),
                ]
              : null,
        ),
        child: item == null
            ? null
            : Tooltip(
                message: item.name,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        item.iconPath,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,
                        gaplessPlayback: true,
                        errorBuilder: (context, error, stackTrace) {
                          final bool isBrass =
                              item.id == V2GameData.itemBrassKey;
                          return Center(
                            child: Icon(
                              isBrass ? Icons.vpn_key_outlined : Icons.key,
                              size: 24,
                              color: isBrass
                                  ? _warmBrass
                                  : const Color(0xFFC4CCD4),
                            ),
                          );
                        },
                      ),
                      if (isSelected)
                        const ColoredBox(
                          color: Color.fromARGB(32, 212, 173, 98),
                        ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildReturnToRoomButton() {
    return Material(
      color: _slotDark,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: const BorderSide(
          color: Color.fromARGB(130, 194, 158, 90),
          width: 1.0,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        splashColor: const Color.fromARGB(40, 194, 158, 90),
        onTap: _exitZoom,
        child: const SizedBox(
          height: 48,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 19,
                  color: _warmBrass,
                ),
                SizedBox(width: 4),
                Text(
                  'Odaya Dön',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.4,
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

  Widget _buildStatusBannerCard() {
    return GestureDetector(
      onTap: () => setState(() => _statusBannerText = null),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: const Color.fromARGB(225, 14, 11, 9),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: const Color.fromARGB(120, 194, 158, 90),
            width: 0.9,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color.fromARGB(185, 0, 0, 0),
              blurRadius: 14,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Text(
          _statusBannerText!,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 13.5,
            height: 1.45,
            color: _ivoryCream,
          ),
        ),
      ),
    );
  }

  Widget _buildHintBannerCard() {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 11, 6, 11),
      decoration: BoxDecoration(
        color: const Color.fromARGB(225, 14, 11, 9),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: const Color.fromARGB(120, 194, 158, 90),
          width: 0.9,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color.fromARGB(180, 0, 0, 0),
            blurRadius: 14,
            offset: Offset(0, 4),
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
              size: 17,
              color: _warmBrass,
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
            constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
            onPressed: () => setState(() => _visualHintBanner = null),
            icon: const Icon(
              Icons.close_rounded,
              size: 17,
              color: Color.fromARGB(170, 237, 227, 208),
            ),
          ),
        ],
      ),
    );
  }
}
