import 'package:material_ui/material_ui.dart';

import '../models/joker_type.dart';
import '../theme/wood_theme.dart';

/// Double-brass-ringed carved walnut coin button for in-game jokers,
/// matching `docs/style_2_classic_wood.jpg`.
class JokerCoinButton extends StatefulWidget {
  const JokerCoinButton({
    super.key,
    required this.joker,
    required this.inventoryCount,
    required this.usedInMatch,
    required this.isActive,
    required this.onTap,
  });

  final JokerType joker;
  final int inventoryCount;
  final bool usedInMatch;
  final bool isActive;
  final VoidCallback onTap;

  @override
  State<JokerCoinButton> createState() => _JokerCoinButtonState();
}

class _JokerCoinButtonState extends State<JokerCoinButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final disabled =
        widget.usedInMatch || (widget.inventoryCount <= 0 && !widget.isActive);

    return GestureDetector(
      onTapDown: (_) {
        if (!disabled) setState(() => _pressed = true);
      },
      onTapUp: (_) {
        if (_pressed) setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () {
        if (_pressed) setState(() => _pressed = false);
      },
      child: AnimatedScale(
        scale: _pressed ? 0.93 : 1.0,
        duration: const Duration(milliseconds: 90),
        child: Opacity(
          opacity: disabled ? 0.45 : 1.0,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Outer sculpted brass rim
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 74,
                height: 74,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: widget.isActive
                        ? const [Colors.white, WoodTheme.goldGlow, WoodTheme.brass]
                        : const [
                            WoodTheme.brassLight,
                            WoodTheme.brass,
                            WoodTheme.brassDark,
                          ],
                  ),
                  boxShadow: [
                    if (widget.isActive)
                      BoxShadow(
                        color: WoodTheme.goldGlow.withValues(alpha: 0.78),
                        blurRadius: 15,
                        spreadRadius: 1.5,
                      ),
                    BoxShadow(
                      color: WoodTheme.walnutDark.withValues(alpha: 0.45),
                      blurRadius: 6,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: WoodTheme.walnutDark.withValues(alpha: 0.6),
                      width: 1.2,
                    ),
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      image: widget.isActive
                          ? null
                          : const DecorationImage(
                              image: AssetImage(
                                'assets/images/walnut_rack_texture.jpg',
                              ),
                              fit: BoxFit.cover,
                            ),
                      gradient: widget.isActive
                          ? const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [WoodTheme.goldGlow, WoodTheme.brass],
                            )
                          : null,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          widget.usedInMatch
                              ? Icons.check_rounded
                              : widget.joker.icon,
                          size: 21,
                          color: widget.isActive
                              ? WoodTheme.walnutDark
                              : WoodTheme.parchmentLight,
                        ),
                        const SizedBox(height: 1.5),
                        Text(
                          widget.joker.shortLabel,
                          style: TextStyle(
                            fontFamily: 'Georgia',
                            fontSize: 11.5,
                            fontWeight: FontWeight.w900,
                            color: widget.isActive
                                ? WoodTheme.walnutDark
                                : WoodTheme.parchmentLight,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              // Remaining count brass badge
              Positioned(
                top: -2,
                right: -2,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6.5, vertical: 2),
                  decoration: BoxDecoration(
                    color: widget.inventoryCount > 0
                        ? WoodTheme.parchmentLight
                        : WoodTheme.crimsonError,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: WoodTheme.walnut, width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: WoodTheme.walnutDark.withValues(alpha: 0.25),
                        blurRadius: 3,
                        offset: const Offset(0, 1.5),
                      ),
                    ],
                  ),
                  child: Text(
                    '${widget.inventoryCount}',
                    style: TextStyle(
                      fontFamily: 'sans-serif',
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: widget.inventoryCount > 0
                          ? WoodTheme.inkDark
                          : Colors.white,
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
