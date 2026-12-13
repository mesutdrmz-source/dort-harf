import 'package:material_ui/material_ui.dart';

import '../models/rank_tier.dart';
import '../services/sound_service.dart';
import '../theme/wood_theme.dart';
import 'game_illustrations.dart';
import 'wood_craft_widgets.dart';

/// Celebratory Warm & Classic Wood dialog shown when the player ascends to a new rank tier.
class RankUpDialog extends StatefulWidget {
  const RankUpDialog({
    super.key,
    required this.fromRank,
    required this.toRank,
    required this.trophies,
  });

  final RankTier fromRank;
  final RankTier toRank;
  final int trophies;

  static Future<void> show(
    BuildContext context, {
    required RankTier fromRank,
    required RankTier toRank,
    required int trophies,
    SoundService? sound,
  }) async {
    sound?.playRankUp();
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Rütbe Atlama',
      barrierColor: Colors.black.withValues(alpha: 0.62),
      transitionDuration: const Duration(milliseconds: 320),
      pageBuilder: (ctx, _, _) => RankUpDialog(
        fromRank: fromRank,
        toRank: toRank,
        trophies: trophies,
      ),
      transitionBuilder: (ctx, anim, _, child) {
        final curved = CurvedAnimation(
          parent: anim,
          curve: Curves.easeOutBack,
          reverseCurve: Curves.easeIn,
        );
        return FadeTransition(
          opacity: anim,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.84, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  @override
  State<RankUpDialog> createState() => _RankUpDialogState();
}

class _RankUpDialogState extends State<RankUpDialog> {
  @override
  Widget build(BuildContext context) {
    final next = RankTier.nextTier(widget.toRank);

    return Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: 324,
          margin: const EdgeInsets.symmetric(horizontal: 20),
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            color: WoodTheme.parchmentLight,
            image: const DecorationImage(
              image: AssetImage('assets/images/parchment_paper_bg.jpg'),
              fit: BoxFit.cover,
              opacity: 0.35,
            ),
            border: Border.all(color: WoodTheme.brass, width: 2.6),
            boxShadow: [
              BoxShadow(
                color: WoodTheme.walnutDark.withValues(alpha: 0.55),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Gold banner
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: const LinearGradient(
                    colors: [WoodTheme.goldGlow, WoodTheme.brass],
                  ),
                  border: Border.all(color: WoodTheme.walnutDark, width: 1.2),
                ),
                child: const Text(
                  'YENİ RÜTBE KAZANILDI!',
                  style: TextStyle(
                    fontFamily: 'Georgia',
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.1,
                    color: WoodTheme.walnutDark,
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Victory crest artwork
              const VictoryCrestArt(isVictory: true, size: 96),
              const SizedBox(height: 10),

              // New rank title
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    widget.toRank.icon,
                    size: 24,
                    color: widget.toRank.accentColor,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      widget.toRank.name,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'Georgia',
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: WoodTheme.inkDark,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              // Rank progression pill
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: WoodTheme.walnut,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: WoodTheme.brassLight, width: 1.2),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.fromRank.name,
                      style: TextStyle(
                        fontFamily: 'sans-serif',
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: WoodTheme.parchmentDark.withValues(alpha: 0.85),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6),
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        size: 14,
                        color: WoodTheme.goldGlow,
                      ),
                    ),
                    Text(
                      widget.toRank.name,
                      style: const TextStyle(
                        fontFamily: 'sans-serif',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w900,
                        color: WoodTheme.goldGlow,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              Text(
                next != null
                    ? '${widget.trophies} kupaya ulaştın! Bir sonraki hedef: ${next.name} (${next.minTrophies} kupa).'
                    : '${widget.trophies} kupa ile zirveye ulaştın — artık gerçek bir Efsane Lügat\'sın!',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'sans-serif',
                  fontSize: 12.5,
                  height: 1.4,
                  color: WoodTheme.inkMuted,
                ),
              ),

              const SizedBox(height: 18),

              SizedBox(
                width: double.infinity,
                child: TactileWoodButton(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  borderRadius: 14,
                  onTap: () => Navigator.of(context).pop(),
                  child: const Center(
                    child: Text(
                      'Harika, Devam Et!',
                      style: TextStyle(
                        fontFamily: 'Georgia',
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: WoodTheme.parchmentLight,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
