import 'package:material_ui/material_ui.dart';

import '../models/cloud_models.dart';
import '../theme/wood_theme.dart';

/// Real illustrated circular medallion avatar loaded from `assets/images/avatar_<id>.jpg`.
class IllustratedAvatar extends StatelessWidget {
  const IllustratedAvatar({
    super.key,
    required this.avatarId,
    this.radius = 20,
    this.showBrassRing = true,
  });

  final String avatarId;
  final double radius;
  final bool showBrassRing;

  @override
  Widget build(BuildContext context) {
    final option = AvatarOption.byId(avatarId);
    final size = radius * 2;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: showBrassRing
            ? Border.all(
                color: WoodTheme.brassLight,
                width: 1.5,
              )
            : null,
        boxShadow: [
          BoxShadow(
            color: WoodTheme.walnutDark.withValues(alpha: 0.38),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipOval(
        child: Image.asset(
          'assets/images/avatar_${option.id}.jpg',
          width: size,
          height: size,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}

/// Real illustrated tabletop scene for "Arkadaşla Oyna" mode card.
class FriendRoomArt extends StatelessWidget {
  const FriendRoomArt({super.key, this.height = 88});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: WoodTheme.walnutDark,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: WoodTheme.brassDark, width: 1.2),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(9),
        child: Image.asset(
          'assets/images/mode_friend_room.jpg',
          width: double.infinity,
          height: height,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}

/// Real illustrated tabletop scene for "Antreman Modu" card.
class TrainingHourglassArt extends StatelessWidget {
  const TrainingHourglassArt({super.key, this.height = 88});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: WoodTheme.walnutDark,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: WoodTheme.brassDark, width: 1.2),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(9),
        child: Image.asset(
          'assets/images/mode_training.jpg',
          width: double.infinity,
          height: height,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}

/// Real wax-sealed parchment scroll medallion for "Günün Kelimesi" card.
class DailyWaxSealArt extends StatelessWidget {
  const DailyWaxSealArt({super.key, this.size = 60});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: WoodTheme.walnutDark.withValues(alpha: 0.35),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipOval(
        child: Image.asset(
          'assets/images/mode_daily_word.jpg',
          width: size,
          height: size,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}

/// Real circular antique gold Oyun Akçesi coin icon.
class AkceCoinIcon extends StatelessWidget {
  const AkceCoinIcon({super.key, this.size = 20});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: WoodTheme.walnutDark.withValues(alpha: 0.35),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: ClipOval(
        child: Image.asset(
          'assets/images/akce_coin.jpg',
          width: size,
          height: size,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}

/// Real Oyun Akçesi shop pack artwork framed cleanly inside a rounded rim.
class AkcePackArt extends StatelessWidget {
  const AkcePackArt({
    super.key,
    required this.imageAsset,
    this.width,
    this.height = 88,
    this.isHighlighted = false,
  });

  final String imageAsset;
  final double? width;
  final double height;
  final bool isHighlighted;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width ?? double.infinity,
      height: height,
      decoration: BoxDecoration(
        color: WoodTheme.walnutDark,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isHighlighted ? WoodTheme.brassLight : WoodTheme.oakEdge,
          width: 1.3,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(9),
        child: Image.asset(
          imageAsset,
          width: width ?? double.infinity,
          height: height,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}

/// Real Victory / Defeat ornamental medallion crest for GameOver screens.
class VictoryCrestArt extends StatelessWidget {
  const VictoryCrestArt({
    super.key,
    required this.isVictory,
    this.size = 84,
  });

  final bool isVictory;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: (isVictory ? WoodTheme.goldGlow : WoodTheme.walnutDark)
                .withValues(alpha: isVictory ? 0.42 : 0.32),
            blurRadius: 14,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipOval(
        child: Image.asset(
          isVictory
              ? 'assets/images/victory_crest.jpg'
              : 'assets/images/defeat_crest.jpg',
          width: size,
          height: size,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}
