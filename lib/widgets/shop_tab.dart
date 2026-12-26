import 'package:material_ui/material_ui.dart';

import '../models/cloud_models.dart';
import '../models/joker_type.dart';
import '../services/monetization_service.dart';
import '../services/sound_service.dart';
import '../services/storage_service.dart';
import '../theme/wood_theme.dart';
import 'game_illustrations.dart';
import 'rewarded_ad_dialog.dart';

/// Dedicated Mağaza (Shop) Tab:
/// - Oyun Akçesi Treasury balance + AdMob Rewarded Ad
/// - Individual Joker Counter (buy exact jokers you want with Akçe)
/// - 4 Oyun Akçesi Packs (2x2 grid with real Gemini artwork & guaranteed contrast)
class ShopTab extends StatelessWidget {
  const ShopTab({
    super.key,
    required this.storage,
    required this.sound,
    required this.monetization,
  });

  final StorageService storage;
  final SoundService sound;
  final MonetizationService monetization;

  Future<void> _watchRewardedAd(BuildContext context) async {
    await sound.playTileTap();
    if (!context.mounted) return;
    final result = await RewardedAdDialog.show(
      context,
      monetization: monetization,
    );
    if (result != null && result.success) {
      await sound.playJoker();
    }
  }

  Future<void> _buyAkcePack(BuildContext context, AkcePackProduct pack) async {
    await sound.playTileTap();
    final result = await monetization.purchaseAkcePack(pack);
    if (result.success) {
      await sound.playJoker();
    }
    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        backgroundColor:
            result.success ? WoodTheme.walnut : WoodTheme.crimsonError,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 72),
        content: Text(
          result.message,
          style: const TextStyle(color: WoodTheme.parchmentLight),
        ),
      ),
    );
  }

  Future<void> _buyJoker(BuildContext context, JokerType joker) async {
    await sound.playTileTap();
    final result = await monetization.buyJokerWithAkce(joker);
    if (result.success) {
      await sound.playJoker();
    }
    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        backgroundColor:
            result.success ? WoodTheme.walnut : WoodTheme.crimsonError,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 72),
        content: Text(
          result.message,
          style: const TextStyle(color: WoodTheme.parchmentLight),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final packs = monetization.akcePacks;
    final row1 = packs.take(2).toList();
    final row2 = packs.skip(2).take(2).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Treasury & Rewarded Ad Hero Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: WoodTheme.walnutDark,
              image: const DecorationImage(
                image: AssetImage('assets/images/walnut_rack_texture.jpg'),
                fit: BoxFit.cover,
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: WoodTheme.brass, width: 2),
              boxShadow: [
                BoxShadow(
                  color: WoodTheme.walnutDark.withValues(alpha: 0.42),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    const AkceCoinIcon(size: 38),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'OYUN AKÇESİ HAZİNEN',
                            style: TextStyle(
                              fontFamily: 'sans-serif',
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1,
                              color: WoodTheme.brassLight,
                            ),
                          ),
                          Text(
                            '${storage.akce} Akçe',
                            style: const TextStyle(
                              fontFamily: 'Georgia',
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: WoodTheme.parchmentLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                          color: WoodTheme.brassLight.withValues(alpha: 0.6),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.auto_awesome_rounded,
                            size: 15,
                            color: WoodTheme.goldGlow,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${storage.totalJokerCount} Joker',
                            style: const TextStyle(
                              fontFamily: 'sans-serif',
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: WoodTheme.parchmentLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: WoodTheme.brass,
                      foregroundColor: WoodTheme.walnutDark,
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                        side: const BorderSide(
                          color: WoodTheme.parchmentLight,
                          width: 1.3,
                        ),
                      ),
                    ),
                    onPressed: () => _watchRewardedAd(context),
                    icon: const Icon(Icons.ondemand_video_rounded, size: 20),
                    label: const Text(
                      'Ödüllü Reklam İzle → Rastgele +1 Joker',
                      style: TextStyle(
                        fontFamily: 'sans-serif',
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // Section 1: 4 Oyun Akçesi Packs (2x2 Grid — immediately visible above the fold)
          const Text(
            'Oyun Akçesi Paketleri',
            style: TextStyle(
              fontFamily: 'Georgia',
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: WoodTheme.inkDark,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'Akçe yükle, istediğin jokeri dilediğin zaman tezgâhtan seç.',
            style: TextStyle(
              fontFamily: 'sans-serif',
              fontSize: 11.5,
              color: WoodTheme.inkMuted,
            ),
          ),
          const SizedBox(height: 10),

          Row(
            children: [
              Expanded(
                child: _AkcePackCard(
                  pack: row1[0],
                  disabled: monetization.isPurchasing,
                  onTap: () => _buyAkcePack(context, row1[0]),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _AkcePackCard(
                  pack: row1[1],
                  disabled: monetization.isPurchasing,
                  onTap: () => _buyAkcePack(context, row1[1]),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _AkcePackCard(
                  pack: row2[0],
                  disabled: monetization.isPurchasing,
                  onTap: () => _buyAkcePack(context, row2[0]),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _AkcePackCard(
                  pack: row2[1],
                  disabled: monetization.isPurchasing,
                  onTap: () => _buyAkcePack(context, row2[1]),
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          // Section 2: Individual Joker Counter (Spend Akçe on any Joker)
          const Text(
            'Joker Tezgahı',
            style: TextStyle(
              fontFamily: 'Georgia',
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: WoodTheme.inkDark,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'Akçenle sadece istediğin jokeri tek tek al. Maçta en fazla 3 joker seçilir, her joker max 1 kez kullanılır.',
            style: TextStyle(
              fontFamily: 'sans-serif',
              fontSize: 11.5,
              color: WoodTheme.inkMuted,
            ),
          ),
          const SizedBox(height: 10),

          ...JokerType.values.map((j) {
            final count = storage.jokerCount(j);
            final canAfford = storage.akce >= j.akcePrice;
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
              decoration: BoxDecoration(
                color: WoodTheme.parchmentLight,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: WoodTheme.oakEdge, width: 1.3),
                boxShadow: [
                  BoxShadow(
                    color: WoodTheme.walnutDark.withValues(alpha: 0.1),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: WoodTheme.walnut,
                      border: Border.all(color: WoodTheme.brassLight, width: 1.6),
                    ),
                    child: Icon(
                      j.icon,
                      size: 20,
                      color: WoodTheme.parchmentLight,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                j.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: 'Georgia',
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w900,
                                  color: WoodTheme.inkDark,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1.5,
                              ),
                              decoration: BoxDecoration(
                                color: WoodTheme.oakMid,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'x$count',
                                style: const TextStyle(
                                  fontFamily: 'sans-serif',
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w900,
                                  color: WoodTheme.inkDark,
                                ),
                              ),
                            ),
                            if (!j.soloCompatible) ...[
                              const SizedBox(width: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5,
                                  vertical: 1.5,
                                ),
                                decoration: BoxDecoration(
                                  color: WoodTheme.parchmentDark,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  'Online',
                                  style: TextStyle(
                                    fontFamily: 'sans-serif',
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                    color: WoodTheme.inkMuted,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          j.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'sans-serif',
                            fontSize: 11.5,
                            color: WoodTheme.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    key: ValueKey('buy_joker_${j.id}'),
                    onTap: monetization.isPurchasing
                        ? null
                        : () => _buyJoker(context, j),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: canAfford
                            ? WoodTheme.walnut
                            : WoodTheme.parchmentDark,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                          color: canAfford
                              ? WoodTheme.brassLight
                              : WoodTheme.oakEdge,
                          width: 1.4,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const AkceCoinIcon(size: 15),
                          const SizedBox(width: 4),
                          Text(
                            '${j.akcePrice}',
                            style: TextStyle(
                              fontFamily: 'sans-serif',
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                              color: canAfford
                                  ? WoodTheme.goldGlow
                                  : WoodTheme.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _AkcePackCard extends StatelessWidget {
  const _AkcePackCard({
    required this.pack,
    required this.disabled,
    required this.onTap,
  });

  final AkcePackProduct pack;
  final bool disabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = pack.isHighlighted;

    // Use explicit Container + local Material (never orphan Ink!) so dark walnut
    // cards always paint directly on top of ParchmentScaffold with crisp contrast.
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        color: isDark ? WoodTheme.walnutDark : WoodTheme.oakLight,
        gradient: isDark
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF5A371E), Color(0xFF331D0F)],
              )
            : const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [WoodTheme.parchmentLight, WoodTheme.oakLight],
              ),
        border: Border.all(
          color: isDark ? WoodTheme.brassLight : WoodTheme.brassDark,
          width: isDark ? 2 : 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: WoodTheme.walnutDark.withValues(alpha: isDark ? 0.35 : 0.16),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: disabled ? null : onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    AkcePackArt(
                      imageAsset: pack.imageAsset,
                      width: double.infinity,
                      height: 88,
                      isHighlighted: isDark,
                    ),
                    if (pack.badge != null)
                      Positioned(
                        top: 5,
                        right: 5,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6.5,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: isDark ? WoodTheme.brass : WoodTheme.walnut,
                            borderRadius: BorderRadius.circular(7),
                            border: Border.all(
                              color: isDark
                                  ? WoodTheme.walnutDark
                                  : WoodTheme.brassLight,
                            ),
                          ),
                          child: Text(
                            pack.badge!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'sans-serif',
                              fontSize: 9.5,
                              fontWeight: FontWeight.w900,
                              color: isDark
                                  ? WoodTheme.walnutDark
                                  : WoodTheme.parchmentLight,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  pack.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Georgia',
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: isDark ? WoodTheme.parchmentLight : WoodTheme.inkDark,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    const AkceCoinIcon(size: 16),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        '+${pack.akceAmount} Akçe',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'sans-serif',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                          color: isDark ? WoodTheme.goldGlow : WoodTheme.walnut,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    color: isDark ? WoodTheme.brass : WoodTheme.walnut,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(
                      color: isDark
                          ? WoodTheme.parchmentLight.withValues(alpha: 0.7)
                          : WoodTheme.brassDark,
                    ),
                  ),
                  child: Text(
                    pack.priceLabel,
                    style: TextStyle(
                      fontFamily: 'sans-serif',
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: isDark
                          ? WoodTheme.walnutDark
                          : WoodTheme.parchmentLight,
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
}
