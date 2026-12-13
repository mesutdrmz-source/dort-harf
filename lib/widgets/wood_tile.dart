import 'package:material_ui/material_ui.dart';

import '../theme/wood_theme.dart';

/// Tactile carved honey-oak letter tile using real wood-grain texture
/// and 3D block depth matching `docs/style_2_classic_wood.jpg`.
class WoodTile extends StatelessWidget {
  const WoodTile({
    super.key,
    required this.letter,
    required this.onTap,
    this.isSelected = false,
    this.isHinted = false,
    this.isLockedChange = false,
    this.isErrorFlash = false,
    this.size = 70,
  });

  final String letter;
  final VoidCallback onTap;
  final bool isSelected;
  final bool isHinted;
  final bool isLockedChange;
  final bool isErrorFlash;
  final double size;

  @override
  Widget build(BuildContext context) {
    final lifted = isSelected || isHinted;

    Color tintColor;
    Color borderColor;
    Color lipColor;
    List<BoxShadow> shadows;

    if (isErrorFlash) {
      tintColor = WoodTheme.crimsonError.withValues(alpha: 0.42);
      borderColor = WoodTheme.crimsonError;
      lipColor = const Color(0xFF7D241B);
      shadows = [
        BoxShadow(
          color: WoodTheme.crimsonError.withValues(alpha: 0.55),
          blurRadius: 14,
          spreadRadius: 1,
        ),
      ];
    } else if (isSelected) {
      tintColor = WoodTheme.goldGlow.withValues(alpha: 0.30);
      borderColor = WoodTheme.goldGlow;
      lipColor = WoodTheme.brassDark;
      shadows = [
        BoxShadow(
          color: WoodTheme.goldGlow.withValues(alpha: 0.78),
          blurRadius: 18,
          spreadRadius: 1.5,
        ),
        BoxShadow(
          color: WoodTheme.walnutDark.withValues(alpha: 0.48),
          blurRadius: 7,
          offset: const Offset(0, 6),
        ),
      ];
    } else if (isHinted) {
      tintColor = WoodTheme.brassLight.withValues(alpha: 0.25);
      borderColor = WoodTheme.brass;
      lipColor = WoodTheme.brassDark;
      shadows = [
        BoxShadow(
          color: WoodTheme.brassLight.withValues(alpha: 0.8),
          blurRadius: 14,
          spreadRadius: 1,
        ),
      ];
    } else if (isLockedChange) {
      tintColor = WoodTheme.forestSuccess.withValues(alpha: 0.22);
      borderColor = WoodTheme.forestSuccess;
      lipColor = const Color(0xFF1F5837);
      shadows = [
        BoxShadow(
          color: WoodTheme.forestSuccess.withValues(alpha: 0.35),
          blurRadius: 10,
        ),
      ];
    } else {
      tintColor = Colors.transparent;
      borderColor = WoodTheme.oakEdge;
      lipColor = const Color(0xFF916535);
      shadows = [
        BoxShadow(
          color: WoodTheme.walnutDark.withValues(alpha: 0.50),
          blurRadius: 5,
          offset: const Offset(0, 4),
        ),
      ];
    }

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        width: size,
        height: size + 6,
        transform: Matrix4.translationValues(0, lifted ? -7 : 0, 0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: lipColor,
          boxShadow: shadows,
        ),
        padding: const EdgeInsets.only(bottom: 4.5),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            color: WoodTheme.oakMid,
            image: DecorationImage(
              image: const AssetImage('assets/images/oak_tile_texture.jpg'),
              fit: BoxFit.cover,
              colorFilter: tintColor == Colors.transparent
                  ? null
                  : ColorFilter.mode(tintColor, BlendMode.srcATop),
            ),
            border: Border.all(
              color: borderColor,
              width: isSelected || isErrorFlash || isLockedChange ? 2.4 : 1.5,
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Subtle carved inner bevel highlight
              Positioned.fill(
                child: Container(
                  margin: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.38),
                      width: 1,
                    ),
                  ),
                ),
              ),
              Text(
                letter,
                style: TextStyle(
                  fontFamily: 'Georgia',
                  fontSize: size * 0.52,
                  fontWeight: FontWeight.w900,
                  color: isErrorFlash ? const Color(0xFF6B140C) : WoodTheme.inkDark,
                  shadows: [
                    Shadow(
                      color: Colors.white.withValues(alpha: 0.55),
                      offset: const Offset(0, 1.2),
                    ),
                    Shadow(
                      color: WoodTheme.walnutDark.withValues(alpha: 0.18),
                      offset: const Offset(0, -0.5),
                    ),
                  ],
                ),
              ),
              if (isHinted && !isSelected)
                const Positioned(
                  top: 4,
                  right: 5,
                  child: Icon(
                    Icons.lightbulb_rounded,
                    size: 14,
                    color: WoodTheme.brassDark,
                  ),
                ),
              if (isLockedChange)
                const Positioned(
                  top: 4,
                  right: 5,
                  child: Icon(
                    Icons.check_circle_rounded,
                    size: 14,
                    color: WoodTheme.forestSuccess,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
