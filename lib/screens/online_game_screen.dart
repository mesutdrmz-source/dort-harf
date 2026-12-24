import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/joker_type.dart';
import '../models/online_models.dart';
import '../services/dictionary_service.dart';
import '../services/monetization_service.dart';
import '../services/online_match_service.dart';
import '../services/sound_service.dart';
import '../services/storage_service.dart';
import '../theme/wood_theme.dart';
import '../widgets/joker_coin_button.dart';
import '../widgets/parchment_scaffold.dart';
import '../widgets/turkish_keyboard.dart';
import '../widgets/wood_craft_widgets.dart';
import '../widgets/wood_tile.dart';
import 'online_game_over_screen.dart';

/// Live 1v1 Online / Friend Match screen styled in Warm & Classic Wood.
class OnlineGameScreen extends StatefulWidget {
  const OnlineGameScreen({
    super.key,
    required this.service,
    required this.dictionary,
    required this.storage,
    required this.sound,
    this.monetization,
  });

  final OnlineMatchService service;
  final DictionaryService dictionary;
  final StorageService storage;
  final SoundService sound;
  final MonetizationService? monetization;

  @override
  State<OnlineGameScreen> createState() => _OnlineGameScreenState();
}

class _OnlineGameScreenState extends State<OnlineGameScreen>
    with TickerProviderStateMixin {
  late final AnimationController _shakeController;
  late final AnimationController _bonusController;
  final ScrollController _chainScrollController = ScrollController();

  int _lastShakeTick = 0;
  int _lastBonusTick = 0;
  int _lastChainLen = 1;
  bool _isErrorFlash = false;
  bool _navigatedToResult = false;

  @override
  void initState() {
    super.initState();
    _lastShakeTick = widget.service.errorShakeTick;
    _lastBonusTick = widget.service.bonusTick;
    _lastChainLen = widget.service.matchState?.chain.length ?? 1;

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

    widget.service.addListener(_onUpdate);
    widget.monetization?.prepareInterstitialIfNextGameShows();
  }

  void _onUpdate() {
    if (!mounted) return;
    final svc = widget.service;

    if (svc.errorShakeTick != _lastShakeTick) {
      _lastShakeTick = svc.errorShakeTick;
      setState(() => _isErrorFlash = true);
      _shakeController.forward(from: 0);
    }

    if (svc.bonusTick != _lastBonusTick) {
      _lastBonusTick = svc.bonusTick;
      _bonusController.forward(from: 0);
    }

    final chainLen = svc.matchState?.chain.length ?? 1;
    if (chainLen != _lastChainLen) {
      _lastChainLen = chainLen;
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

    if (svc.phase == OnlineConnectionPhase.matchEnded &&
        svc.matchResult != null &&
        !_navigatedToResult) {
      _navigatedToResult = true;
      final res = svc.matchResult!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => OnlineGameOverScreen(
              service: svc,
              result: res,
              dictionary: widget.dictionary,
              storage: widget.storage,
              sound: widget.sound,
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
    widget.service.removeListener(_onUpdate);
    _shakeController.dispose();
    _bonusController.dispose();
    _chainScrollController.dispose();
    if (!_navigatedToResult) {
      widget.service.dispose();
    }
    super.dispose();
  }

  Future<void> _confirmForfeit() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: WoodTheme.parchmentLight,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: WoodTheme.brass, width: 2),
        ),
        title: const Text(
          'Maçtan çekilmek istiyor musun?',
          style: TextStyle(
            fontFamily: 'Georgia',
            fontWeight: FontWeight.w800,
            color: WoodTheme.inkDark,
          ),
        ),
        content: const Text(
          'Maçtan ayrılırsan rakibin hükmen galip sayılır.',
          style: TextStyle(fontFamily: 'sans-serif', color: WoodTheme.inkMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Maça Dön',
                style: TextStyle(color: WoodTheme.walnut)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: WoodTheme.crimsonError,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Çekil'),
          ),
        ],
      ),
    );

    if (leave == true && mounted) {
      widget.service.forfeitMatch();
    }
  }

  @override
  Widget build(BuildContext context) {
    final svc = widget.service;
    final state = svc.matchState;
    if (state == null) {
      return const ParchmentScaffold(
        body: Center(
          child: CircularProgressIndicator(color: WoodTheme.walnut),
        ),
      );
    }

    final me = svc.me;
    final opponent = svc.opponent;
    final isMyTurn = svc.isMyTurn;
    final letters = svc.displayLetters;
    final previousEntries = state.chain.length > 1
        ? state.chain.sublist(0, state.chain.length - 1)
        : const <OnlineChainEntry>[];

    final myLoadout = me?.loadout ?? const <JokerType>[];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmForfeit();
      },
      child: ParchmentScaffold(
        body: Column(
          children: [
            // Top Bar: My Card | Brass Stopwatch | Opponent Card
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: _PlayerWoodCard(
                      username: me?.username ?? 'Sen',
                      rankName: me?.rankName ?? 'Acemi',
                      isActiveTurn: isMyTurn,
                      alignRight: false,
                      onExitTap: _confirmForfeit,
                    ),
                  ),
                  const SizedBox(width: 6),
                  BrassStopwatch(
                    seconds: svc.displayRemainingSeconds,
                    progress: svc.timerProgress,
                    bonusController: _bonusController,
                    lastBonusSeconds: svc.lastBonusSeconds,
                    pressureActive: svc.pressureActiveThisTurn,
                    size: 72,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _PlayerWoodCard(
                      username: opponent?.username ?? 'Rakip',
                      rankName: opponent?.rankName ?? 'Acemi',
                      isActiveTurn: !isMyTurn,
                      alignRight: true,
                    ),
                  ),
                ],
              ),
            ),

            // Round & Turn Indicator Pill
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: isMyTurn ? WoodTheme.walnut : WoodTheme.parchmentLight,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isMyTurn ? WoodTheme.brassLight : WoodTheme.oakEdge,
                ),
              ),
              child: Text(
                'Tur ${state.round} • ${isMyTurn ? "SENİN SIRAN!" : "${opponent?.username ?? "Rakip"} düşünüyor..."}',
                style: TextStyle(
                  fontFamily: 'Georgia',
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color:
                      isMyTurn ? WoodTheme.parchmentLight : WoodTheme.inkMuted,
                ),
              ),
            ),

            // Word Chain Area
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                child: previousEntries.isEmpty
                    ? Center(
                        child: Text(
                          isMyTurn
                              ? 'Başlangıç kelimesi hazır!\nBir harfe dokun ve ilk hamleni yap.'
                              : '${opponent?.username ?? "Rakip"} ilk hamlesini düşünüyor...',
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
                        itemCount: previousEntries.length,
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        itemBuilder: (context, i) {
                          final entry = previousEntries[i];
                          final isRecent = i >= previousEntries.length - 2;
                          final byMe = entry.byPlayerId == svc.myPlayerId;
                          return Opacity(
                            opacity: isRecent ? 1.0 : 0.55,
                            child: Column(
                              children: [
                                StitchedWordTicket(
                                  word: entry.word,
                                  badgeText: entry.byUsername != null
                                      ? (byMe ? 'Sen' : entry.byUsername!)
                                      : null,
                                  badgeHighlight: byMe,
                                ),
                                const BrassChainArrow(height: 16),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ),

            // Feedback Banner
            SizedBox(
              height: 28,
              child: Center(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 160),
                  child: svc.bannerText != null
                      ? Container(
                          key: ValueKey(svc.bannerText),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: svc.bannerIsError
                                ? WoodTheme.crimsonSoft
                                : WoodTheme.parchmentDark,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: svc.bannerIsError
                                  ? WoodTheme.crimsonError
                                  : WoodTheme.brass,
                            ),
                          ),
                          child: Text(
                            svc.bannerText!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'sans-serif',
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: svc.bannerIsError
                                  ? WoodTheme.crimsonError
                                  : WoodTheme.inkDark,
                            ),
                          ),
                        )
                      : Text(
                          isMyTurn
                              ? (svc.selectedIndex != null
                                  ? '${svc.selectedIndex! + 1}. harfi değiştirmek için klavyeden seç'
                                  : 'Değiştirmek istediğin harfe dokun')
                              : 'Sıran gelinceye kadar sıradaki hamleni düşünebilirsin',
                          key: ValueKey('turn_${isMyTurn}_${svc.selectedIndex}'),
                          style: const TextStyle(
                            fontFamily: 'sans-serif',
                            fontSize: 11.5,
                            color: WoodTheme.inkMuted,
                          ),
                        ),
                ),
              ),
            ),

            const SizedBox(height: 8),

            // 4 Carved Wooden Letter Tiles with Shake Animation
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
                    isHighlighted: isMyTurn,
                    isDoubleLetter: svc.isDoubleLetterActive,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: List.generate(4, (i) {
                        return WoodTile(
                          key: ValueKey('online_tile_$i'),
                          letter: letters[i],
                          size: tileSize,
                          isSelected: isMyTurn && svc.selectedIndex == i,
                          isHinted: isMyTurn && svc.hintedIndex == i,
                          isLockedChange: svc.isDoubleLetterActive &&
                              svc.firstChangedIndex == i,
                          isErrorFlash: _isErrorFlash,
                          onTap: () => svc.selectTile(i),
                        );
                      }),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 12),

            // Locked Pre-Match 3-Joker Bar
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: myLoadout.map((joker) {
                final used = me?.usedJokers.contains(joker) ?? false;
                final lockedByConsecutivePass =
                    joker == JokerType.pass && state.lastMoveWasPass;
                final isActive = joker == JokerType.doubleLetter &&
                    svc.isDoubleLetterActive;
                return JokerCoinButton(
                  key: ValueKey('online_joker_${joker.id}'),
                  joker: joker,
                  inventoryCount: widget.storage.jokerCount(joker),
                  usedInMatch: used || lockedByConsecutivePass || !isMyTurn,
                  isActive: isActive,
                  onTap: () => svc.useJoker(joker),
                );
              }).toList(),
            ),

            const SizedBox(height: 10),

            // Turkish QWERTY Keyboard (enabled only on your turn)
            TurkishKeyboard(
              onLetterTap: svc.inputLetter,
              onClearTap: svc.clearSelection,
              enabled: isMyTurn,
            ),
          ],
        ),
      ),
    );
  }
}

class _PlayerWoodCard extends StatelessWidget {
  const _PlayerWoodCard({
    required this.username,
    required this.rankName,
    required this.isActiveTurn,
    required this.alignRight,
    this.onExitTap,
  });

  final String username;
  final String rankName;
  final bool isActiveTurn;
  final bool alignRight;
  final VoidCallback? onExitTap;

  @override
  Widget build(BuildContext context) {
    return RivetedWoodPlaque(
      isHighlighted: isActiveTurn,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      child: Row(
        mainAxisAlignment:
            alignRight ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (onExitTap != null) ...[
            GestureDetector(
              onTap: onExitTap,
              child: const Icon(
                Icons.flag_outlined,
                size: 16,
                color: WoodTheme.inkMuted,
              ),
            ),
            const SizedBox(width: 5),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: alignRight
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  username,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Georgia',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    color: WoodTheme.inkDark,
                  ),
                ),
                Text(
                  rankName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'sans-serif',
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: WoodTheme.inkMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
