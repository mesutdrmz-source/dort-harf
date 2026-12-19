import 'package:material_ui/material_ui.dart';

import '../models/online_models.dart';
import '../services/dictionary_service.dart';
import '../services/monetization_service.dart';
import '../services/online_match_service.dart';
import '../services/sound_service.dart';
import '../services/storage_service.dart';
import '../theme/wood_theme.dart';
import '../widgets/game_illustrations.dart';
import '../widgets/parchment_scaffold.dart';
import '../widgets/rank_up_dialog.dart';
import '../widgets/wood_craft_widgets.dart';
import '../widgets/word_meaning_sheet.dart';
import 'online_game_screen.dart';
import 'online_lobby_screen.dart';

/// Post-match summary for Online Quick Match & Friend Room (with TDK meanings + Rematch).
class OnlineGameOverScreen extends StatefulWidget {
  const OnlineGameOverScreen({
    super.key,
    required this.service,
    required this.result,
    required this.dictionary,
    required this.storage,
    required this.sound,
    this.monetization,
  });

  final OnlineMatchService service;
  final OnlineMatchResult result;
  final DictionaryService dictionary;
  final StorageService storage;
  final SoundService sound;
  final MonetizationService? monetization;

  @override
  State<OnlineGameOverScreen> createState() => _OnlineGameOverScreenState();
}

class _OnlineGameOverScreenState extends State<OnlineGameOverScreen> {
  bool _navigatedToRematch = false;

  @override
  void initState() {
    super.initState();
    widget.service.addListener(_onServiceUpdate);
    final promotion = widget.service.takeRankPromotion();
    if (promotion != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        await RankUpDialog.show(
          context,
          fromRank: promotion.from,
          toRank: promotion.to,
          trophies: widget.storage.trophies,
          sound: widget.sound,
        );
        if (!mounted) return;
        widget.monetization?.maybeShowInterstitialAfterGame();
      });
    } else {
      Future<void>.delayed(const Duration(milliseconds: 350), () {
        if (!mounted) return;
        widget.monetization?.maybeShowInterstitialAfterGame();
      });
    }
  }

  void _onServiceUpdate() {
    if (!mounted) return;
    if (widget.service.phase == OnlineConnectionPhase.inMatch &&
        widget.service.matchState != null &&
        !_navigatedToRematch) {
      _navigatedToRematch = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => OnlineGameScreen(
              service: widget.service,
              dictionary: widget.dictionary,
              storage: widget.storage,
              sound: widget.sound,
              monetization: widget.monetization,
            ),
          ),
        );
      });
      return;
    }
    setState(() {});
  }

  @override
  void dispose() {
    widget.service.removeListener(_onServiceUpdate);
    if (!_navigatedToRematch) {
      widget.service.dispose();
    }
    super.dispose();
  }

  String _reasonText(String reason, bool won) {
    switch (reason) {
      case 'disconnect':
        return won ? 'Rakibin bağlantısı koptu' : 'Bağlantı kesildi';
      case 'forfeit':
        return won ? 'Rakip maçtan çekildi' : 'Maçtan çekildin';
      default:
        return won ? 'Rakibin süresi doldu!' : 'Süren doldu!';
    }
  }

  @override
  Widget build(BuildContext context) {
    final res = widget.result;
    final myId = widget.service.myPlayerId;
    final won = res.winnerId == myId;
    final trophyDelta = res.trophyDeltaByPlayer[myId] ?? 0;
    final currentRank = widget.storage.currentRank;

    final iVotedRematch = widget.service.rematchVotes.contains(myId);
    final friendVotedRematch =
        widget.service.rematchVotes.any((id) => id != myId);

    return ParchmentScaffold(
      body: Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
        child: Column(
          children: [
            VictoryCrestArt(isVictory: won, size: 82),
            const SizedBox(height: 8),
            // Victory / Defeat Ribbon
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 9),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: LinearGradient(
                  colors: won
                      ? const [WoodTheme.brassLight, WoodTheme.brass]
                      : const [WoodTheme.walnutLight, WoodTheme.walnut],
                ),
                border: Border.all(
                  color: won ? WoodTheme.walnutDark : WoodTheme.brassLight,
                  width: 1.8,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    won ? Icons.emoji_events_rounded : Icons.hourglass_bottom_rounded,
                    color: won ? WoodTheme.walnutDark : WoodTheme.parchmentLight,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    won ? 'KAZANDIN!' : 'KAYBETTİN',
                    style: TextStyle(
                      fontFamily: 'Georgia',
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2,
                      color: won ? WoodTheme.walnutDark : WoodTheme.parchmentLight,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Result Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
              decoration: BoxDecoration(
                color: WoodTheme.parchmentLight,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: WoodTheme.oakEdge, width: 1.6),
              ),
              child: Column(
                children: [
                  Text(
                    _reasonText(res.reason, won),
                    style: const TextStyle(
                      fontFamily: 'Georgia',
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: WoodTheme.inkDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (res.isRanked)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: trophyDelta >= 0
                            ? WoodTheme.forestSoft
                            : WoodTheme.crimsonSoft,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: trophyDelta >= 0
                              ? WoodTheme.forestSuccess
                              : WoodTheme.crimsonError,
                        ),
                      ),
                      child: Text(
                        '${trophyDelta >= 0 ? "+$trophyDelta" : "$trophyDelta"} Kupa • ${currentRank.name} (${widget.storage.trophies})',
                        style: TextStyle(
                          fontFamily: 'sans-serif',
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: trophyDelta >= 0
                              ? WoodTheme.forestSuccess
                              : WoodTheme.crimsonError,
                        ),
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: WoodTheme.parchmentDark,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'Arkadaş Maçı (Oda ${res.roomCode ?? ""}) • Kupa Etkisiz',
                        style: const TextStyle(
                          fontFamily: 'sans-serif',
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: WoodTheme.inkMuted,
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  Text(
                    'Toplam ${res.chain.length - 1} yeni kelime türetildi (${res.roundsPlayed} tur)',
                    style: const TextStyle(
                      fontFamily: 'sans-serif',
                      fontSize: 12,
                      color: WoodTheme.inkMuted,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // Interactive Word Chain Header
            const Row(
              children: [
                Icon(Icons.menu_book_rounded, size: 18, color: WoodTheme.walnut),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Bu Ne Demek? (TDK anlamı için kelimeye dokun)',
                    style: TextStyle(
                      fontFamily: 'sans-serif',
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: WoodTheme.inkDark,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            // Clickable Word Chain
            Expanded(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: WoodTheme.parchmentDark.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: WoodTheme.oakEdge.withValues(alpha: 0.6),
                  ),
                ),
                child: SingleChildScrollView(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      for (var i = 0; i < res.chain.length; i++) ...[
                        Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () {
                              widget.sound.playTileTap();
                              WordMeaningSheet.show(
                                context,
                                word: res.chain[i].word,
                                meanings: widget.dictionary
                                    .meaningsOf(res.chain[i].word),
                              );
                            },
                            borderRadius: BorderRadius.circular(10),
                            child: Ink(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                gradient: LinearGradient(
                                  colors: i == 0
                                      ? const [
                                          WoodTheme.walnutLight,
                                          WoodTheme.walnut,
                                        ]
                                      : const [
                                          WoodTheme.oakLight,
                                          WoodTheme.oakMid,
                                        ],
                                ),
                                border: Border.all(
                                  color: i == 0
                                      ? WoodTheme.brassLight
                                      : WoodTheme.oakEdge,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    res.chain[i].word,
                                    style: TextStyle(
                                      fontFamily: 'Georgia',
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.5,
                                      color: i == 0
                                          ? WoodTheme.parchmentLight
                                          : WoodTheme.inkDark,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(
                                    Icons.info_outline_rounded,
                                    size: 13,
                                    color: i == 0
                                        ? WoodTheme.brassLight
                                        : WoodTheme.inkMuted,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        if (i < res.chain.length - 1)
                          const Icon(
                            Icons.arrow_forward_rounded,
                            size: 14,
                            color: WoodTheme.brassDark,
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 14),

            // Bottom Actions (Quick Match vs Friend Room Rematch)
            if (res.isFriendMode) ...[
              if (friendVotedRematch && !iVotedRematch)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Arkadaşın Rövanş istiyor!',
                    style: const TextStyle(
                      fontFamily: 'sans-serif',
                      fontWeight: FontWeight.w800,
                      color: WoodTheme.forestSuccess,
                    ),
                  ),
                ),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: WoodTheme.walnut,
                        side: const BorderSide(color: WoodTheme.walnut, width: 2),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () {
                        widget.service.leaveFriendRoom();
                        Navigator.of(context).pop();
                      },
                      icon: const Icon(Icons.exit_to_app_rounded, size: 19),
                      label: const Text('Odadan Çık'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: TactileWoodButton(
                      enabled: !iVotedRematch,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      borderRadius: 14,
                      onTap: iVotedRematch ? null : widget.service.requestRematch,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.replay_rounded,
                            size: 20,
                            color: WoodTheme.goldGlow,
                          ),
                          const SizedBox(width: 7),
                          Flexible(
                            child: Text(
                              iVotedRematch
                                  ? 'Arkadaş Bekleniyor...'
                                  : (friendVotedRematch
                                      ? 'Rövanşı Kabul Et!'
                                      : 'Rövanş İste'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'Georgia',
                                fontWeight: FontWeight.w900,
                                color: WoodTheme.parchmentLight,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ] else ...[
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: WoodTheme.walnut,
                        side: const BorderSide(color: WoodTheme.walnut, width: 2),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.home_rounded, size: 20),
                      label: const Text('Ana Menü'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: TactileWoodButton(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      borderRadius: 14,
                      onTap: () {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute<void>(
                            builder: (_) => OnlineLobbyScreen(
                              kind: OnlineLobbyKind.quick,
                              dictionary: widget.dictionary,
                              storage: widget.storage,
                              sound: widget.sound,
                              monetization: widget.monetization,
                            ),
                          ),
                        );
                      },
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.flash_on_rounded,
                            color: WoodTheme.goldGlow,
                            size: 20,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Yeni Online Maç',
                            style: TextStyle(
                              fontFamily: 'Georgia',
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                              color: WoodTheme.parchmentLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
