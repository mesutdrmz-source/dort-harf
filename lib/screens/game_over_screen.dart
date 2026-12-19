import 'package:material_ui/material_ui.dart';

import '../models/game_result.dart';
import '../services/cloud_service.dart';
import '../services/dictionary_service.dart';
import '../services/monetization_service.dart';
import '../services/sound_service.dart';
import '../services/storage_service.dart';
import '../theme/wood_theme.dart';
import '../widgets/game_illustrations.dart';
import '../widgets/parchment_scaffold.dart';
import '../widgets/wood_craft_widgets.dart';
import '../widgets/word_meaning_sheet.dart';
import 'training_game_screen.dart';

/// Post-match summary screen with interactive "Bu Ne Demek?" TDK word chain.
class GameOverScreen extends StatefulWidget {
  const GameOverScreen({
    super.key,
    required this.result,
    required this.dictionary,
    required this.storage,
    required this.sound,
    this.cloud,
    this.monetization,
  });

  final TrainingGameResult result;
  final DictionaryService dictionary;
  final StorageService storage;
  final SoundService sound;
  final CloudService? cloud;
  final MonetizationService? monetization;

  @override
  State<GameOverScreen> createState() => _GameOverScreenState();
}

class _GameOverScreenState extends State<GameOverScreen> {
  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      widget.monetization?.maybeShowInterstitialAfterGame();
    });
  }

  @override
  Widget build(BuildContext context) {
    final result = widget.result;
    final dictionary = widget.dictionary;
    final storage = widget.storage;
    final sound = widget.sound;
    return ParchmentScaffold(
      body: Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
        child: Column(
          children: [
            VictoryCrestArt(isVictory: result.isNewRecord, size: 82),
            const SizedBox(height: 8),
            // Header Ribbon
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: LinearGradient(
                  colors: result.isNewRecord
                      ? const [WoodTheme.brassLight, WoodTheme.brass]
                      : const [WoodTheme.walnutLight, WoodTheme.walnut],
                ),
                border: Border.all(
                  color: result.isNewRecord
                      ? WoodTheme.walnutDark
                      : WoodTheme.brassLight,
                  width: 1.8,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    result.isNewRecord
                        ? Icons.emoji_events_rounded
                        : Icons.hourglass_disabled_rounded,
                    color: result.isNewRecord
                        ? WoodTheme.walnutDark
                        : WoodTheme.parchmentLight,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    result.isNewRecord ? 'YENİ REKOR!' : 'SÜRE DOLDU',
                    style: TextStyle(
                      fontFamily: 'Georgia',
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2,
                      color: result.isNewRecord
                          ? WoodTheme.walnutDark
                          : WoodTheme.parchmentLight,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // Score Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
              decoration: BoxDecoration(
                color: WoodTheme.parchmentLight,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: WoodTheme.oakEdge, width: 1.6),
              ),
              child: Column(
                children: [
                  Text(
                    result.variant.title,
                    style: const TextStyle(
                      fontFamily: 'sans-serif',
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: WoodTheme.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${result.wordsProduced} Kelime',
                    style: const TextStyle(
                      fontFamily: 'Georgia',
                      fontSize: 34,
                      fontWeight: FontWeight.w900,
                      color: WoodTheme.inkDark,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _MiniStat(
                        label: 'Önceki Rekor',
                        value: '${result.previousBest}',
                      ),
                      _MiniStat(
                        label: 'Süre',
                        value: '${result.durationSeconds} sn',
                      ),
                      _MiniStat(
                        label: 'Joker',
                        value: '${result.jokersUsedCount}',
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Interactive Word Chain Section Header
            Row(
              children: [
                const Icon(
                  Icons.menu_book_rounded,
                  size: 18,
                  color: WoodTheme.walnut,
                ),
                const SizedBox(width: 6),
                const Expanded(
                  child: Text(
                    'Bu Ne Demek? (Anlamı için kelimeye dokun)',
                    style: TextStyle(
                      fontFamily: 'sans-serif',
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: WoodTheme.inkDark,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            // Scrollable Chain Pills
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
                      for (var i = 0; i < result.chain.length; i++) ...[
                        _ClickableWordChip(
                          word: result.chain[i],
                          isStarter: i == 0,
                          onTap: () {
                            sound.playTileTap();
                            WordMeaningSheet.show(
                              context,
                              word: result.chain[i],
                              meanings: dictionary.meaningsOf(result.chain[i]),
                            );
                          },
                        ),
                        if (i < result.chain.length - 1)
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

            // Action Buttons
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
                    label: const Text(
                      'Ana Menü',
                      style: TextStyle(
                        fontFamily: 'sans-serif',
                        fontWeight: FontWeight.w800,
                      ),
                    ),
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
                          builder: (_) => TrainingGameScreen(
                            dictionary: dictionary,
                            storage: storage,
                            sound: sound,
                            variant: result.variant,
                            cloud: widget.cloud,
                            monetization: widget.monetization,
                          ),
                        ),
                      );
                    },
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.replay_rounded,
                          size: 20,
                          color: WoodTheme.goldGlow,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Tekrar Oyna',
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
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'sans-serif',
            fontSize: 11,
            color: WoodTheme.inkMuted,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontFamily: 'Georgia',
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: WoodTheme.inkDark,
          ),
        ),
      ],
    );
  }
}

class _ClickableWordChip extends StatelessWidget {
  const _ClickableWordChip({
    required this.word,
    required this.isStarter,
    required this.onTap,
  });

  final String word;
  final bool isStarter;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            gradient: LinearGradient(
              colors: isStarter
                  ? const [WoodTheme.walnutLight, WoodTheme.walnut]
                  : const [WoodTheme.oakLight, WoodTheme.oakMid],
            ),
            border: Border.all(
              color: isStarter ? WoodTheme.brassLight : WoodTheme.oakEdge,
              width: 1.4,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                word,
                style: TextStyle(
                  fontFamily: 'Georgia',
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5,
                  color: isStarter
                      ? WoodTheme.parchmentLight
                      : WoodTheme.inkDark,
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.info_outline_rounded,
                size: 13,
                color: isStarter
                    ? WoodTheme.brassLight
                    : WoodTheme.inkMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
