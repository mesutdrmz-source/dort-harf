import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../controllers/training_game_controller.dart';
import '../models/game_result.dart';
import '../models/joker_type.dart';
import '../services/cloud_service.dart';
import '../services/dictionary_service.dart';
import '../services/monetization_service.dart';
import '../services/sound_service.dart';
import '../services/storage_service.dart';
import '../theme/wood_theme.dart';
import '../widgets/joker_coin_button.dart';
import '../widgets/parchment_scaffold.dart';
import '../widgets/turkish_keyboard.dart';
import '../widgets/wood_craft_widgets.dart';
import '../widgets/wood_tile.dart';
import 'game_over_screen.dart';

/// Main gameplay screen for Phase 1 Training Mode (Free & Word of the Day).
class TrainingGameScreen extends StatefulWidget {
  const TrainingGameScreen({
    super.key,
    required this.dictionary,
    required this.storage,
    required this.sound,
    required this.variant,
    this.cloud,
    this.monetization,
    this.customStarterWord,
  });

  final DictionaryService dictionary;
  final StorageService storage;
  final SoundService sound;
  final TrainingModeVariant variant;
  final CloudService? cloud;
  final MonetizationService? monetization;
  final String? customStarterWord;

  @override
  State<TrainingGameScreen> createState() => _TrainingGameScreenState();
}

class _TrainingGameScreenState extends State<TrainingGameScreen>
    with TickerProviderStateMixin {
  late final TrainingGameController _controller;
  late final AnimationController _shakeController;
  late final AnimationController _bonusController;
  final ScrollController _chainScrollController = ScrollController();

  int _lastShakeTick = 0;
  int _lastBonusTick = 0;
  int _lastChainLength = 1;
  bool _navigatedToResult = false;
  bool _isErrorFlash = false;

  @override
  void initState() {
    super.initState();
    _controller = TrainingGameController(
      dictionary: widget.dictionary,
      storage: widget.storage,
      sound: widget.sound,
      variant: widget.variant,
      customStarterWord: widget.customStarterWord,
    );

    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() => _isErrorFlash = false);
        }
      });

    _bonusController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );

    _controller.addListener(_onControllerUpdate);
    _controller.startTimer();
    widget.monetization?.prepareInterstitialIfNextGameShows();
  }

  void _onControllerUpdate() {
    if (!mounted) return;

    if (_controller.errorShakeTick != _lastShakeTick) {
      _lastShakeTick = _controller.errorShakeTick;
      setState(() => _isErrorFlash = true);
      _shakeController.forward(from: 0);
    }

    if (_controller.bonusTick != _lastBonusTick) {
      _lastBonusTick = _controller.bonusTick;
      _bonusController.forward(from: 0);
    }

    if (_controller.chain.length != _lastChainLength) {
      _lastChainLength = _controller.chain.length;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_chainScrollController.hasClients) {
          _chainScrollController.animateTo(
            _chainScrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
          );
        }
      });
    }

    if (_controller.isGameOver &&
        _controller.result != null &&
        !_navigatedToResult) {
      _navigatedToResult = true;
      final res = _controller.result!;
      widget.cloud?.submitTrainingScore(
        isDaily: res.variant == TrainingModeVariant.daily,
        date: DateTime.now(),
        chainLength: res.wordsProduced,
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => GameOverScreen(
              result: res,
              dictionary: widget.dictionary,
              storage: widget.storage,
              sound: widget.sound,
              cloud: widget.cloud,
              monetization: widget.monetization,
            ),
          ),
        );
      });
    }

    setState(() {});
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerUpdate);
    _controller.dispose();
    _shakeController.dispose();
    _bonusController.dispose();
    _chainScrollController.dispose();
    super.dispose();
  }

  Future<void> _confirmExit() async {
    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: WoodTheme.parchmentLight,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: WoodTheme.brass, width: 2),
        ),
        title: const Text(
          'Oyundan çıkılsın mı?',
          style: TextStyle(
            fontFamily: 'Georgia',
            fontWeight: FontWeight.w800,
            color: WoodTheme.inkDark,
          ),
        ),
        content: Text(
          _controller.wordsProduced > 0
              ? 'Şimdi bitirirsen kurduğun ${_controller.wordsProduced} kelimelik zincirin özetini ve TDK anlamlarını görebilirsin.'
              : 'Mevcut antreman turu sonlandırılacak.',
          style: const TextStyle(
            fontFamily: 'sans-serif',
            color: WoodTheme.inkMuted,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Devam Et',
                style: TextStyle(color: WoodTheme.walnut)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: WoodTheme.walnut,
              foregroundColor: WoodTheme.parchmentLight,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(_controller.wordsProduced > 0 ? 'Bitir & Özeti Gör' : 'Çık'),
          ),
        ],
      ),
    );

    if (shouldExit == true && mounted) {
      if (_controller.wordsProduced > 0) {
        await _controller.endGameNow();
      } else {
        Navigator.of(context).pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final previousWords = _controller.chain.length > 1
        ? _controller.chain.sublist(0, _controller.chain.length - 1)
        : const <String>[];
    final letters = _controller.displayLetters;
    final liveBest = math.max(_controller.previousBest, _controller.wordsProduced);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmExit();
      },
      child: ParchmentScaffold(
        body: Column(
          children: [
            // Top bar: Exit + Chain score | Brass Stopwatch | Best score
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Left badge: Chain count + back
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          InkWell(
                            onTap: _confirmExit,
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: WoodTheme.parchmentDark,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: WoodTheme.oakEdge),
                              ),
                              child: const Icon(
                                Icons.arrow_back_rounded,
                                size: 20,
                                color: WoodTheme.inkDark,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          RivetedWoodPlaque(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.link_rounded,
                                  size: 15,
                                  color: WoodTheme.brassDark,
                                ),
                                const SizedBox(width: 4),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Text(
                                      'ZİNCİR',
                                      style: TextStyle(
                                        fontFamily: 'sans-serif',
                                        fontSize: 8.5,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.6,
                                        color: WoodTheme.inkMuted,
                                      ),
                                    ),
                                    Text(
                                      '${_controller.wordsProduced}',
                                      style: const TextStyle(
                                        fontFamily: 'Georgia',
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w900,
                                        height: 1.05,
                                        color: WoodTheme.inkDark,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Center Brass Pocket Stopwatch
                  BrassStopwatch(
                    seconds: _controller.remainingSeconds,
                    progress: _controller.timerProgress,
                    bonusController: _bonusController,
                    lastBonusSeconds: _controller.lastBonusSeconds,
                    size: 74,
                  ),

                  // Right badge: Record
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: RivetedWoodPlaque(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.emoji_events_rounded,
                              size: 15,
                              color: WoodTheme.brassDark,
                            ),
                            const SizedBox(width: 4),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  'REKOR',
                                  style: TextStyle(
                                    fontFamily: 'sans-serif',
                                    fontSize: 8.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.6,
                                    color: WoodTheme.inkMuted,
                                  ),
                                ),
                                Text(
                                  '$liveBest',
                                  style: const TextStyle(
                                    fontFamily: 'Georgia',
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w900,
                                    height: 1.05,
                                    color: WoodTheme.inkDark,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Mode pill
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: WoodTheme.parchmentLight,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: WoodTheme.oakEdge.withValues(alpha: 0.7),
                ),
              ),
              child: Text(
                widget.variant.title,
                style: const TextStyle(
                  fontFamily: 'Georgia',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: WoodTheme.walnut,
                ),
              ),
            ),

            // Previous words parchment chain
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                child: previousWords.isEmpty
                    ? Center(
                        child: Text(
                          'Bir harfe dokun, tek tuşla\nyeni Türkçe kelime türet!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'sans-serif',
                            fontSize: 13.5,
                            height: 1.4,
                            color: WoodTheme.inkMuted.withValues(alpha: 0.85),
                          ),
                        ),
                      )
                    : ListView.builder(
                        controller: _chainScrollController,
                        itemCount: previousWords.length,
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        itemBuilder: (context, i) {
                          final w = previousWords[i];
                          final isRecent = i >= previousWords.length - 2;
                          return Opacity(
                            opacity: isRecent ? 1.0 : 0.55,
                            child: Column(
                              children: [
                                StitchedWordTicket(word: w),
                                const BrassChainArrow(),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ),

            // Feedback banner (fixed height so tiles never jump)
            SizedBox(
              height: 28,
              child: Center(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 160),
                  child: _controller.feedbackText != null
                      ? Container(
                          key: ValueKey(_controller.feedbackText),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: _controller.feedbackIsError
                                ? WoodTheme.crimsonSoft
                                : WoodTheme.parchmentDark,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: _controller.feedbackIsError
                                  ? WoodTheme.crimsonError
                                  : WoodTheme.brass,
                            ),
                          ),
                          child: Text(
                            _controller.feedbackText!,
                            style: TextStyle(
                              fontFamily: 'sans-serif',
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _controller.feedbackIsError
                                  ? WoodTheme.crimsonError
                                  : WoodTheme.inkDark,
                            ),
                          ),
                        )
                      : Text(
                          _controller.selectedIndex != null
                              ? '${_controller.selectedIndex! + 1}. harfi değiştirmek için klavyeden harf seç'
                              : 'Değiştirmek istediğin harf taşına dokun',
                          key: ValueKey('hint_${_controller.selectedIndex}'),
                          style: const TextStyle(
                            fontFamily: 'sans-serif',
                            fontSize: 12,
                            color: WoodTheme.inkMuted,
                          ),
                        ),
                ),
              ),
            ),

            const SizedBox(height: 8),

            // Center Walnut Tile Tray with 4 carved oak tiles + shake animation
            AnimatedBuilder(
              animation: _shakeController,
              builder: (context, child) {
                final t = _shakeController.value;
                final dx = math.sin(t * math.pi * 6) * (1 - t) * 10;
                return Transform.translate(offset: Offset(dx, 0), child: child);
              },
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final tileSize =
                      ((constraints.maxWidth - 84) / 4).clamp(54.0, 72.0);
                  return WoodTileRack(
                    isHighlighted: true,
                    isDoubleLetter: _controller.isDoubleLetterMode,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: List.generate(4, (i) {
                        return WoodTile(
                          key: ValueKey('tile_$i'),
                          letter: letters[i],
                          size: tileSize,
                          isSelected: _controller.selectedIndex == i,
                          isHinted: _controller.hintedIndex == i,
                          isLockedChange: _controller.isDoubleLetterMode &&
                              _controller.firstChangedIndex == i,
                          isErrorFlash: _isErrorFlash,
                          onTap: () => _controller.selectTile(i),
                        );
                      }),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 14),

            // 3 Solo-Compatible Brass-Rimmed Joker Coins
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: JokerType.soloJokers.map((joker) {
                return JokerCoinButton(
                  key: ValueKey('joker_${joker.id}'),
                  joker: joker,
                  inventoryCount: widget.storage.jokerCount(joker),
                  usedInMatch: _controller.isJokerUsedInMatch(joker),
                  isActive: joker == JokerType.doubleLetter &&
                      _controller.isDoubleLetterMode,
                  onTap: () => _controller.activateJoker(joker),
                );
              }).toList(),
            ),

            const SizedBox(height: 12),

            // Tactile Turkish QWERTY Keyboard
            TurkishKeyboard(
              onLetterTap: _controller.inputLetter,
              onClearTap: _controller.clearSelection,
              enabled: !_controller.isGameOver,
            ),
          ],
        ),
      ),
    );
  }
}
