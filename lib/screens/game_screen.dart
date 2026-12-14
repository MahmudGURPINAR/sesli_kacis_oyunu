import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import '../data/game_data.dart';
import '../services/audio_service.dart';
import '../services/gemini_service.dart';
import 'passcode_screen.dart';
import 'v2_document_viewer.dart';
import 'v2_temp_data.dart';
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

  const GameScreen({super.key, this.initialBlindMode = false});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  static const int _initialPage = 4000;
  static const bool _showHotspotGuides = true;
  static const Color _antiqueGold = Color(0xFFD4AF37);
  static const Color _ivoryCream = Color(0xFFF3EAD8);

  final AudioService _audioService = AudioService();
  final GeminiService _geminiService = GeminiService();
  final Set<String> _activeFlags = <String>{};
  final List<String> _inventoryIds = <String>[];
  String? _selectedItemId;
  late PageController _pageController;

  late bool _isBlindMode;
  bool _isZoomedIn = false;
  int _currentPage = _initialPage;
  int _currentWallIndex = 0;
  int _blindHotspotIndex = 0;
  bool _hasHeardBlindZoomHint = false;
  bool _isHintLoading = false;
  String? _visualHintBanner;
  String? _statusBannerText;

  V2WallModel get _currentWall => V2TempData.walls[_currentWallIndex];

  List<V2HotspotModel> _currentActiveHotspots() =>
      V2TempData.getActiveHotspots(_currentWall.id, _activeFlags);

  int _safeBlindHotspotIndex(List<V2HotspotModel> hotspots) {
    if (hotspots.isEmpty) return 0;
    return _blindHotspotIndex.clamp(0, hotspots.length - 1);
  }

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

  List<String> _legacySolvedIdsFromFlags() {
    return [
      if (_activeFlags.contains('brass_key_taken')) 'obj_1',
      if (_activeFlags.contains('cabinet_unlocked')) 'obj_2',
      if (_activeFlags.contains('iron_key_taken')) 'obj_3',
      if (_activeFlags.contains('door_unlocked')) 'obj_4',
    ];
  }

  void _onVisualPageChanged(int page) {
    final newIndex = page % V2TempData.walls.length;
    setState(() {
      _currentPage = page;
      _currentWallIndex = newIndex;
      _statusBannerText = null;
    });
    _audioService.playEffect('tap.mp3');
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
    _audioService.playEffect('tap.mp3');
    setState(() {
      _isZoomedIn = true;
      _visualHintBanner = null;
      _statusBannerText = null;
    });
  }

  void _exitZoom() {
    if (!_isZoomedIn) return;
    _audioService.playEffect('tap.mp3');
    setState(() {
      _isZoomedIn = false;
      _statusBannerText = null;
    });
  }

  void _onCloseupVerticalDragEnd(DragEndDetails details) {
    final double velocity = details.primaryVelocity ?? 0;
    if (velocity > 300) {
      _exitZoom();
    }
  }

  void _enterBlindModeFromHud() {
    final hotspots = _currentActiveHotspots();
    final bool keepZoom = _isZoomedIn && hotspots.isNotEmpty;

    setState(() {
      _isBlindMode = true;
      _isZoomedIn = keepZoom;
      _blindHotspotIndex = 0;
      _visualHintBanner = null;
      _statusBannerText = null;
    });
    _audioService.playEffect('tap.mp3');
    if (keepZoom) {
      final first = hotspots.first;
      _audioService.speak(
        'Görme engelli modu açıldı. ${_currentWall.name} yakın incelemesindesin. '
        'Önünde ${hotspots.length} öğe var. İlk öğe: ${first.name}. '
        '${first.blindDescription}',
      );
    } else {
      _audioService.speak(
        'Görme engelli modu açıldı. Şu an ${_currentWall.name} önündesin. '
        '${V2TempData.getWallBlindDescription(_currentWall.id, _activeFlags)}',
      );
    }
  }

  void _exitBlindMode() {
    _audioService.playEffect('tap.mp3');
    _audioService.stopSpeaking();
    _pageController.dispose();
    _pageController = PageController(initialPage: _currentPage);
    setState(() {
      _isBlindMode = false;
      _statusBannerText = null;
      _visualHintBanner = null;
    });
  }

  void _showVisualStatus(String message) {
    setState(() {
      _visualHintBanner = null;
      _statusBannerText = message;
    });
  }

  // --- Hotspot Etkileşimleri (Standart Görsel Mod) ---

  Future<void> _onHotspotTapped(V2HotspotModel hs) async {
    switch (hs.id) {
      case 'hs_letter':
        setState(() {
          _activeFlags.add('letter_read');
          _statusBannerText = null;
          _visualHintBanner = null;
        });
        _audioService.playEffect('tap.mp3');
        await V2DocumentViewer.show(
          context: context,
          title: V2TempData.letterTitle,
          body: V2TempData.letterBody,
          bgImagePath: V2TempData.paperLetterBgPath,
          isBook: false,
          onCloseTap: () => _audioService.playEffect('tap.mp3'),
        );
        break;

      case 'hs_lamp':
        if (!_activeFlags.contains('lamp_lifted')) {
          setState(() {
            _activeFlags.add('lamp_lifted');
          });
          _audioService.playEffect('success.mp3');
          _showVisualStatus(
            'Gaz lambasını kaldırdın. Altında küçük bir şey parlıyor!',
          );
        } else {
          _audioService.playEffect('tap.mp3');
          _showVisualStatus('Sönmüş eski bir gaz lambası.');
        }
        break;

      case 'hs_brass_key':
        setState(() {
          _activeFlags.add('brass_key_taken');
          if (!_inventoryIds.contains('item_brass_key')) {
            _inventoryIds.add('item_brass_key');
          }
        });
        _audioService.playEffect('success.mp3');
        _showVisualStatus('Küçük Pirinç Anahtar envantere eklendi.');
        break;

      case 'hs_cabinet_lock':
        if (_selectedItemId == 'item_brass_key') {
          setState(() {
            _activeFlags.add('cabinet_unlocked');
            _inventoryIds.remove('item_brass_key');
            _selectedItemId = null;
          });
          _audioService.playEffect('success.mp3');
          _showVisualStatus('Pirinç kilit açıldı! Dolap kapağı aralandı.');
        } else if (_selectedItemId != null) {
          _audioService.playEffect('error.mp3');
          _showVisualStatus('Seçtiğin eşya bu kilide uymuyor.');
        } else {
          _audioService.playEffect('error.mp3');
          _showVisualStatus(
            _inventoryIds.isNotEmpty
                ? 'Camlı dolap kilitli. Açmak için alttaki envanterden bir eşya seçip dene.'
                : 'Camlı dolap kilitli. Zarif ve küçük bir anahtar gerekiyor.',
          );
        }
        break;

      case 'hs_book':
        setState(() {
          _activeFlags.add('book_read');
          _statusBannerText = null;
          _visualHintBanner = null;
        });
        _audioService.playEffect('tap.mp3');
        await V2DocumentViewer.show(
          context: context,
          title: V2TempData.bookTitle,
          body: V2TempData.bookBody,
          bgImagePath: V2TempData.paperBookBgPath,
          isBook: true,
          marginNote: V2TempData.bookMarginNote,
          onCloseTap: () => _audioService.playEffect('tap.mp3'),
        );
        break;

      case 'hs_painting':
        setState(() {
          _activeFlags.add('painting_opened');
        });
        _audioService.playEffect('success.mp3');
        _showVisualStatus(
          'Tablo menteşesinden yana açıldı! Arkasında gizli bir çelik kasa var.',
        );
        break;

      case 'hs_safe_dial':
        await _openSafePasscode();
        break;

      case 'hs_iron_key':
        setState(() {
          _activeFlags.add('iron_key_taken');
          if (!_inventoryIds.contains('item_iron_key')) {
            _inventoryIds.add('item_iron_key');
          }
        });
        _audioService.playEffect('success.mp3');
        _showVisualStatus('Büyük Demir Anahtar envantere eklendi.');
        break;

      case 'hs_door_lock':
        if (_selectedItemId == 'item_iron_key') {
          setState(() {
            _activeFlags.add('door_unlocked');
            _inventoryIds.remove('item_iron_key');
            _selectedItemId = null;
          });
          _audioService.playEffect('door_open.mp3');
          await _openVictoryScreen();
        } else if (_selectedItemId != null) {
          _audioService.playEffect('error.mp3');
          _showVisualStatus('Seçtiğin eşya bu ağır kilide uymuyor.');
        } else {
          _audioService.playEffect('error.mp3');
          _showVisualStatus(
            _inventoryIds.isNotEmpty
                ? 'Ağır meşe kapı kilitli. Açmak için alttaki envanterden bir eşya seçip dene.'
                : 'Ağır meşe kapı kilitli. Büyük bir anahtar gerekiyor.',
          );
        }
        break;
    }
  }

  Future<void> _openSafePasscode() async {
    final bool? unlocked = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (_) => PasscodeScreen(
          audioService: _audioService,
          isBlindMode: _isBlindMode,
          expectedPasscode: V2TempData.safePasscode,
          objectName: 'Çelik Kasa',
        ),
      ),
    );

    if (!mounted) return;

    if (unlocked == true) {
      setState(() {
        _activeFlags.add('safe_unlocked');
        _blindHotspotIndex = 0;
      });
      _audioService.playEffect('success.mp3');
      if (_isBlindMode) {
        _audioService.speak(
          'Çelik kasa açıldı. İçinde iri bir demir anahtar duruyor. '
          'Almak için çift tıkla.',
        );
      } else {
        _showVisualStatus('Kasa açıldı! İçinde iri bir demir anahtar duruyor.');
      }
    } else if (_isBlindMode) {
      _audioService.speak('Şifre ekranından çıkıldı. Çelik kasa önündesin.');
    }
  }

  Future<void> _openVictoryScreen() async {
    final String? action = await Navigator.push<String>(
      context,
      MaterialPageRoute<String>(
        builder: (_) => VictoryScreen(
          audioService: _audioService,
          isBlindMode: _isBlindMode,
          victoryText: GameData.victoryMessage,
          victoryImagePath: 'assets/images/victory_bg.png',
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
      _activeFlags.clear();
      _inventoryIds.clear();
      _selectedItemId = null;
      _isZoomedIn = false;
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
      _isBlindMode ? V2TempData.storyIntroBlind : V2TempData.storyIntroVisual,
    );
  }

  void _onInventorySlotTap(V2ItemModel item) {
    _audioService.playEffect('tap.mp3');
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
        _audioService.playEffect('tap.mp3');
        _audioService.speak('Odaya döndün. ${_currentWall.name} önündesin.');
      } else {
        _audioService.playEffect('tap.mp3');
        _audioService.speak(
          'Zaten oda görünümündesin. İncelemek için çift tıkla, '
          'cebindeki eşyalar için yukarı kaydır.',
        );
      }
    }
  }

  void _cycleBlindInventory() {
    _audioService.playEffect('tap.mp3');
    if (_inventoryIds.isEmpty) {
      _audioService.speak('Cebin şu an boş.');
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

    final V2ItemModel? item = V2TempData.getItemById(nextId);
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
      _audioService.playEffect('tap.mp3');
      if (hotspots.isEmpty) return;

      final int currentSafe = _safeBlindHotspotIndex(hotspots);
      setState(() {
        _blindHotspotIndex = (currentSafe + delta + hotspots.length) %
            hotspots.length;
      });
      return;
    }

    final wallCount = V2TempData.walls.length;
    setState(() {
      _currentPage += delta;
      _currentWallIndex = (_currentWallIndex + delta + wallCount) % wallCount;
    });
    _audioService.stopSpeaking();
    _audioService.playEffect('tap.mp3');
  }

  void _onBlindSingleTap() {
    _audioService.playEffect('tap.mp3');
    if (_isZoomedIn) {
      final hotspots = _currentActiveHotspots();
      if (hotspots.isEmpty) {
        _audioService.speak('Bu duvarda inceleyecek başka bir şey kalmadı.');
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
      '${V2TempData.getWallBlindDescription(_currentWall.id, _activeFlags)}',
    );
  }

  Future<void> _onBlindDoubleTap() async {
    final hotspots = _currentActiveHotspots();

    if (!_isZoomedIn) {
      if (hotspots.isEmpty) {
        _audioService.playEffect('tap.mp3');
        _audioService.speak('Bu duvarda inceleyecek başka bir şey kalmadı.');
        return;
      }

      final bool showFirstTimeHint = !_hasHeardBlindZoomHint;
      setState(() {
        _isZoomedIn = true;
        _blindHotspotIndex = 0;
        _hasHeardBlindZoomHint = true;
      });
      _audioService.playEffect('tap.mp3');

      final first = hotspots.first;
      final String hintSuffix = showFirstTimeHint
          ? ' Öğeler arasında sağa sola kaydır, etkileşim için çift tıkla, '
                'odaya dönmek için aşağı kaydır.'
          : '';
      _audioService.speak(
        '${_currentWall.name} yakından inceleniyor. Önünde ${hotspots.length} öğe var. '
        'İlk öğe: ${first.name}. ${first.blindDescription}$hintSuffix',
      );
      return;
    }

    if (hotspots.isEmpty) {
      _audioService.playEffect('tap.mp3');
      _audioService.speak('Bu duvarda inceleyecek başka bir şey kalmadı.');
      return;
    }

    final int safeIdx = _safeBlindHotspotIndex(hotspots);
    if (safeIdx != _blindHotspotIndex) {
      setState(() => _blindHotspotIndex = safeIdx);
    }
    await _onBlindHotspotInteract(hotspots[safeIdx]);
  }

  Future<void> _onBlindHotspotInteract(V2HotspotModel hs) async {
    switch (hs.id) {
      case 'hs_letter':
        setState(() {
          _activeFlags.add('letter_read');
        });
        _audioService.playEffect('tap.mp3');
        _audioService.speak(
          '${V2TempData.letterTitle}. ${V2TempData.letterBody}',
        );
        break;

      case 'hs_lamp':
        if (!_activeFlags.contains('lamp_lifted')) {
          setState(() {
            _activeFlags.add('lamp_lifted');
          });
          _audioService.playEffect('success.mp3');
          _audioService.speak(
            'Gaz lambasını kaldırdın. Altında küçük bir şey parlıyor. '
            'Sağa veya sola kaydırıp yeni öğeyi bulabilirsin.',
          );
        } else {
          _audioService.playEffect('tap.mp3');
          _audioService.speak(
            'Sönmüş eski bir gaz lambası, zaten kenara çekilmiş.',
          );
        }
        break;

      case 'hs_brass_key':
        setState(() {
          _activeFlags.add('brass_key_taken');
          if (!_inventoryIds.contains('item_brass_key')) {
            _inventoryIds.add('item_brass_key');
          }
          final updated = _currentActiveHotspots();
          _blindHotspotIndex = _safeBlindHotspotIndex(updated);
        });
        _audioService.playEffect('success.mp3');
        _audioService.speak(
          'Küçük Pirinç Anahtar cebine eklendi. '
          'Cebindeki eşyaları seçmek için yukarı kaydırabilirsin.',
        );
        break;

      case 'hs_cabinet_lock':
        if (_selectedItemId == 'item_brass_key') {
          setState(() {
            _activeFlags.add('cabinet_unlocked');
            _inventoryIds.remove('item_brass_key');
            _selectedItemId = null;
            _blindHotspotIndex = 0;
          });
          _audioService.playEffect('success.mp3');
          _audioService.speak(
            'Pirinç kilit açıldı ve dolap kapağı aralandı. '
            'İçeride eski deri ciltli bir kitap duruyor. İncelemek için çift tıkla.',
          );
        } else if (_selectedItemId != null) {
          _audioService.playEffect('error.mp3');
          _audioService.speak(
            'Elindeki eşya bu kilide uymuyor. '
            'Başka eşya seçmek için yukarı kaydırabilirsin.',
          );
        } else if (_inventoryIds.isNotEmpty) {
          _audioService.playEffect('error.mp3');
          _audioService.speak(
            'Camlı dolap kilitli. Elini cebine attın. '
            'Cebindeki eşyayı seçmek için yukarı kaydırıp tekrar çift tıkla.',
          );
        } else {
          _audioService.playEffect('error.mp3');
          _audioService.speak(
            'Camlı dolap kilitli. Zarif ve küçük bir anahtar gerekiyor.',
          );
        }
        break;

      case 'hs_book':
        setState(() {
          _activeFlags.add('book_read');
        });
        _audioService.playEffect('tap.mp3');
        _audioService.speak(
          '${V2TempData.bookTitle}. ${V2TempData.bookBodyBlind}',
        );
        break;

      case 'hs_painting':
        setState(() {
          _activeFlags.add('painting_opened');
          _blindHotspotIndex = 0;
        });
        _audioService.playEffect('success.mp3');
        _audioService.speak(
          'Tablo menteşesinden yana açıldı. Arkasında gizli bir çelik kasa var. '
          'Şifreyi girmek için çift tıkla.',
        );
        break;

      case 'hs_safe_dial':
        await _openSafePasscode();
        break;

      case 'hs_iron_key':
        setState(() {
          _activeFlags.add('iron_key_taken');
          if (!_inventoryIds.contains('item_iron_key')) {
            _inventoryIds.add('item_iron_key');
          }
          _isZoomedIn = false;
          _blindHotspotIndex = 0;
        });
        _audioService.playEffect('success.mp3');
        _audioService.speak(
          'Büyük Demir Anahtar cebine eklendi. '
          'Kasada başka bir şey kalmadı, oda görünümüne döndün.',
        );
        break;

      case 'hs_door_lock':
        if (_selectedItemId == 'item_iron_key') {
          setState(() {
            _activeFlags.add('door_unlocked');
            _inventoryIds.remove('item_iron_key');
            _selectedItemId = null;
          });
          _audioService.playEffect('door_open.mp3');
          await _openVictoryScreen();
        } else if (_selectedItemId != null) {
          _audioService.playEffect('error.mp3');
          _audioService.speak('Elindeki eşya bu ağır kilide uymuyor.');
        } else if (_inventoryIds.isNotEmpty) {
          _audioService.playEffect('error.mp3');
          _audioService.speak(
            'Ağır meşe kapı kilitli. Elini cebine attın. '
            'Cebindeki eşyayı seçmek için yukarı kaydırıp tekrar çift tıkla.',
          );
        } else {
          _audioService.playEffect('error.mp3');
          _audioService.speak(
            'Ağır meşe kapı kilitli. Büyük bir anahtar gerekiyor.',
          );
        }
        break;
    }
  }

  // --- Gemini AI İpucu ---

  Future<void> _requestHint() async {
    if (_isHintLoading) return;

    setState(() {
      _isHintLoading = true;
      if (!_isBlindMode) {
        _statusBannerText = null;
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
        solvedObjectIds: _legacySolvedIdsFromFlags(),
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
      return _buildBlindView();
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
                        final wallIndex = pageIndex % V2TempData.walls.length;
                        final wall = V2TempData.walls[wallIndex];
                        return _buildAnimatedWallPage(pageIndex, wall);
                      },
                    ),
                  ),
                ),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 280),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animation) {
                    return FadeTransition(
                      opacity: animation,
                      child: ScaleTransition(
                        scale: Tween<double>(
                          begin: 0.92,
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
                if (!_isZoomedIn) _buildEdgeTurnArrow(isLeft: true),
                if (!_isZoomedIn) _buildEdgeTurnArrow(isLeft: false),
                _buildTopHud(),
                _buildBottomOverlayStack(),
              ],
            ),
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
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _enterZoom,
        child: _buildWallScene(wall),
      ),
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

  Widget _buildCloseupScene(V2WallModel wall) {
    final String closeupPath = V2TempData.getCloseupImagePath(
      wall.id,
      _activeFlags,
    );
    final String stateLabel = V2TempData.getCloseupStateLabel(
      wall.id,
      _activeFlags,
    );
    final List<V2HotspotModel> hotspots = V2TempData.getActiveHotspots(
      wall.id,
      _activeFlags,
    );

    return KeyedSubtree(
      key: ValueKey('closeup_${wall.id}'),
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onVerticalDragEnd: _onCloseupVerticalDragEnd,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final double w = constraints.maxWidth;
            final double h = constraints.maxHeight;

            return Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  closeupPath,
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
                  errorBuilder: (context, error, stackTrace) {
                    return _buildFallbackCloseupPreview(wall, stateLabel);
                  },
                ),
                const IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: [0.0, 0.18, 0.84, 1.0],
                        colors: [
                          Color.fromARGB(150, 6, 6, 10),
                          Color.fromARGB(0, 6, 6, 10),
                          Color.fromARGB(0, 6, 6, 10),
                          Color.fromARGB(175, 6, 6, 10),
                        ],
                      ),
                    ),
                  ),
                ),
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

  Widget _buildFallbackCloseupPreview(V2WallModel wall, String stateLabel) {
    return Stack(
      fit: StackFit.expand,
      children: [
        _buildFallbackWallPreview(wall),
        Positioned(
          top: 86,
          left: 16,
          right: 16,
          child: SafeArea(
            bottom: false,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color.fromARGB(210, 14, 12, 20),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: const Color.fromARGB(175, 212, 175, 55),
                    width: 1,
                  ),
                ),
                child: Text(
                  stateLabel,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.6,
                    color: _antiqueGold,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHotspotGuide(V2HotspotModel hs) {
    return Container(
      decoration: BoxDecoration(
        color: const Color.fromARGB(48, 212, 175, 55),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color.fromARGB(185, 212, 175, 55),
          width: 1.4,
        ),
      ),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: const Color.fromARGB(200, 10, 10, 16),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          hs.name,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: _ivoryCream,
          ),
        ),
      ),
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
                if (_isZoomedIn)
                  const SizedBox(width: 48)
                else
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
                      if (!_isZoomedIn)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(V2TempData.walls.length, (
                            index,
                          ) {
                            final bool isActive = index == _currentWallIndex;
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              margin: const EdgeInsets.symmetric(
                                horizontal: 3.5,
                              ),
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
                        )
                      else
                        const Text(
                          'Yakın İnceleme',
                          style: TextStyle(
                            fontSize: 11,
                            letterSpacing: 1.4,
                            color: Color.fromARGB(200, 212, 175, 55),
                          ),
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
                isLeft
                    ? Icons.chevron_left_rounded
                    : Icons.chevron_right_rounded,
                size: 26,
                color: const Color.fromARGB(215, 243, 234, 216),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomOverlayStack() {
    final V2ItemModel? selectedItem = _selectedItemId == null
        ? null
        : V2TempData.getItemById(_selectedItemId!);

    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_statusBannerText != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
              child: _buildStatusBannerCard(),
            ),
          if (_visualHintBanner != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: _buildHintBannerCard(),
            ),
          if (_isZoomedIn)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Center(child: _buildReturnToRoomButton()),
            ),
          if (selectedItem != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color.fromARGB(220, 16, 14, 22),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: const Color.fromARGB(185, 212, 175, 55),
                      width: 1,
                    ),
                  ),
                  child: Text(
                    'Seçili: ${selectedItem.name}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.4,
                      color: _antiqueGold,
                    ),
                  ),
                ),
              ),
            ),
          _buildInventoryBar(),
        ],
      ),
    );
  }

  Widget _buildInventoryBar() {
    return Container(
      decoration: const BoxDecoration(
        color: Color.fromARGB(215, 10, 10, 15),
        border: Border(
          top: BorderSide(color: Color.fromARGB(135, 212, 175, 55), width: 1),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 74,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(4, (slotIndex) {
              final V2ItemModel? item = slotIndex < _inventoryIds.length
                  ? V2TempData.getItemById(_inventoryIds[slotIndex])
                  : null;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6.0),
                child: _buildInventorySlot(item),
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _buildInventorySlot(V2ItemModel? item) {
    final bool isSelected = item != null && _selectedItemId == item.id;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: item == null ? null : () => _onInventorySlotTap(item),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: isSelected
              ? const Color.fromARGB(85, 212, 175, 55)
              : const Color.fromARGB(150, 20, 18, 28),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? _antiqueGold
                : item != null
                ? const Color.fromARGB(130, 212, 175, 55)
                : const Color.fromARGB(60, 243, 234, 216),
            width: isSelected ? 2.0 : 1.0,
          ),
          boxShadow: isSelected
              ? const [
                  BoxShadow(
                    color: Color.fromARGB(115, 212, 175, 55),
                    blurRadius: 10,
                    spreadRadius: 0.5,
                  ),
                ]
              : null,
        ),
        padding: const EdgeInsets.all(7),
        child: item == null
            ? null
            : Tooltip(
                message: item.name,
                child: Image.asset(
                  item.iconPath,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    final bool isBrass = item.id == 'item_brass_key';
                    return Icon(
                      isBrass ? Icons.vpn_key_outlined : Icons.key,
                      size: 26,
                      color: isBrass ? _antiqueGold : const Color(0xFFC4CCD4),
                    );
                  },
                ),
              ),
      ),
    );
  }

  Widget _buildReturnToRoomButton() {
    return Material(
      color: const Color.fromARGB(215, 14, 12, 20),
      shape: const StadiumBorder(
        side: BorderSide(color: Color.fromARGB(175, 212, 175, 55), width: 1.2),
      ),
      elevation: 8,
      shadowColor: const Color.fromARGB(180, 0, 0, 0),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: _exitZoom,
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20, vertical: 11),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.keyboard_arrow_down, size: 22, color: _antiqueGold),
              SizedBox(width: 6),
              Text(
                'Odaya Dön',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.8,
                  color: _ivoryCream,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBannerCard() {
    return GestureDetector(
      onTap: () => setState(() => _statusBannerText = null),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        decoration: BoxDecoration(
          color: const Color.fromARGB(220, 14, 12, 20),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: const Color.fromARGB(155, 212, 175, 55),
            width: 1.1,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color.fromARGB(185, 0, 0, 0),
              blurRadius: 16,
              offset: Offset(0, 6),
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
    );
  }
}
