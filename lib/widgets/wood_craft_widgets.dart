import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/wood_theme.dart';

/// Classic double-hairline parchment border with concave vintage book corner ornaments,
/// matching `docs/style_2_classic_wood.jpg`.
class OrnateParchmentFramePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final outer = Rect.fromLTWH(8, 8, size.width - 16, size.height - 16);
    final inner = Rect.fromLTWH(12, 12, size.width - 24, size.height - 24);
    const corner = 12.0;

    final p1 = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = WoodTheme.oakEdge.withValues(alpha: 0.45);
    final p2 = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = WoodTheme.brassDark.withValues(alpha: 0.30);

    canvas.drawPath(_notchedCornerPath(outer, corner), p1);
    canvas.drawPath(_notchedCornerPath(inner, corner * 0.75), p2);
  }

  Path _notchedCornerPath(Rect r, double c) {
    return Path()
      ..moveTo(r.left + c, r.top)
      ..lineTo(r.right - c, r.top)
      ..quadraticBezierTo(r.right - c, r.top + c, r.right, r.top + c)
      ..lineTo(r.right, r.bottom - c)
      ..quadraticBezierTo(r.right - c, r.bottom - c, r.right - c, r.bottom)
      ..lineTo(r.left + c, r.bottom)
      ..quadraticBezierTo(r.left + c, r.bottom - c, r.left, r.bottom - c)
      ..lineTo(r.left, r.top + c)
      ..quadraticBezierTo(r.left + c, r.top + c, r.left + c, r.top)
      ..close();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// 3D pushable wooden/brass tactile game button with physical press compression.
class TactileWoodButton extends StatefulWidget {
  const TactileWoodButton({
    super.key,
    required this.onTap,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    this.borderRadius = 16,
    this.isPrimary = true,
    this.useWalnutTexture = true,
    this.enabled = true,
  });

  final VoidCallback? onTap;
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final bool isPrimary;
  final bool useWalnutTexture;
  final bool enabled;

  @override
  State<TactileWoodButton> createState() => _TactileWoodButtonState();
}

class _TactileWoodButtonState extends State<TactileWoodButton> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (!widget.enabled || widget.onTap == null) return;
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final lipHeight = _pressed ? 2.0 : 5.0;
    final offsetY = _pressed ? 3.0 : 0.0;

    return GestureDetector(
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) {
        _setPressed(false);
        if (widget.enabled) widget.onTap?.call();
      },
      onTapCancel: () => _setPressed(false),
      child: Opacity(
        opacity: widget.enabled ? 1.0 : 0.55,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 5),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 80),
            transform: Matrix4.translationValues(0, offsetY, 0),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(widget.borderRadius),
              color: widget.isPrimary
                  ? const Color(0xFF28160B)
                  : WoodTheme.brassDark,
              boxShadow: [
                BoxShadow(
                  color: WoodTheme.walnutDark.withValues(alpha: 0.45),
                  blurRadius: _pressed ? 4 : 10,
                  offset: Offset(0, _pressed ? 2 : 5),
                ),
              ],
            ),
            padding: EdgeInsets.only(bottom: lipHeight),
            child: Container(
              padding: widget.padding,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(widget.borderRadius - 1),
                image: widget.useWalnutTexture
                    ? const DecorationImage(
                        image: AssetImage('assets/images/walnut_rack_texture.jpg'),
                        fit: BoxFit.cover,
                      )
                    : null,
                gradient: widget.isPrimary
                    ? LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          WoodTheme.walnutLight.withValues(alpha: 0.55),
                          WoodTheme.walnutDark.withValues(alpha: 0.72),
                        ],
                      )
                    : const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [WoodTheme.brassLight, WoodTheme.brass],
                      ),
                border: Border.all(
                  color: widget.isPrimary
                      ? WoodTheme.brassLight
                      : WoodTheme.walnutDark,
                  width: 2,
                ),
              ),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Antique brass pocket stopwatch matching `docs/style_2_classic_wood.jpg`.
class BrassStopwatch extends StatelessWidget {
  const BrassStopwatch({
    super.key,
    required this.seconds,
    required this.progress,
    required this.bonusController,
    required this.lastBonusSeconds,
    this.pressureActive = false,
    this.size = 78,
  });

  final double seconds;
  final double progress;
  final AnimationController bonusController;
  final double lastBonusSeconds;
  final bool pressureActive;
  final double size;

  @override
  Widget build(BuildContext context) {
    final displaySec = seconds.ceil().clamp(0, 99);
    final isUrgent = seconds <= 4.0 || pressureActive;
    final isWarn = seconds <= 7.0 && !isUrgent;

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        SizedBox(
          width: size,
          height: size + 12,
          child: CustomPaint(
            painter: _PocketWatchPainter(
              progress: progress,
              isUrgent: isUrgent,
              isWarn: isWarn,
              pressureActive: pressureActive,
            ),
            child: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Center(
                child: Text(
                  '$displaySec',
                  style: TextStyle(
                    fontFamily: 'Georgia',
                    fontSize: size * 0.31,
                    fontWeight: FontWeight.w900,
                    color: isUrgent ? WoodTheme.crimsonError : WoodTheme.inkDark,
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          top: -4,
          right: -22,
          child: AnimatedBuilder(
            animation: bonusController,
            builder: (context, _) {
              if (!bonusController.isAnimating || lastBonusSeconds <= 0) {
                return const SizedBox.shrink();
              }
              final v = bonusController.value;
              return Transform.translate(
                offset: Offset(0, -v * 20),
                child: Opacity(
                  opacity: (1.0 - v).clamp(0.0, 1.0),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: WoodTheme.forestSuccess,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white, width: 1),
                    ),
                    child: Text(
                      '+${lastBonusSeconds.toInt()}s',
                      style: const TextStyle(
                        fontFamily: 'sans-serif',
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _PocketWatchPainter extends CustomPainter {
  _PocketWatchPainter({
    required this.progress,
    required this.isUrgent,
    required this.isWarn,
    required this.pressureActive,
  });

  final double progress;
  final bool isUrgent;
  final bool isWarn;
  final bool pressureActive;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    final c = Offset(size.width / 2, size.height - r);

    // Top ring loop + winding crown + side pusher
    final brassRingPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..color = WoodTheme.brassDark;
    canvas.drawCircle(Offset(c.dx, c.dy - r - 6), 5.5, brassRingPaint);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(c.dx, c.dy - r - 1), width: 11, height: 6),
        const Radius.circular(2),
      ),
      Paint()..color = WoodTheme.brass,
    );
    // Side pusher at 45 deg
    canvas.save();
    canvas.translate(c.dx + r * 0.72, c.dy - r * 0.72);
    canvas.rotate(math.pi / 4);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-3, -4, 6, 7),
        const Radius.circular(1.5),
      ),
      Paint()..color = WoodTheme.brassDark,
    );
    canvas.restore();

    // Drop shadow
    canvas.drawCircle(
      c.translate(0, 3),
      r * 0.96,
      Paint()
        ..color = WoodTheme.walnutDark.withValues(alpha: 0.42)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );

    // Outer metallic brass bezel
    canvas.drawCircle(
      c,
      r * 0.96,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: pressureActive
              ? const [Color(0xFFE74C3C), Color(0xFF922B21)]
              : const [WoodTheme.brassLight, WoodTheme.brass, WoodTheme.brassDark],
        ).createShader(Rect.fromCircle(center: c, radius: r * 0.96)),
    );

    // Inner recessed bezel lip
    canvas.drawCircle(
      c,
      r * 0.85,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = WoodTheme.walnutDark.withValues(alpha: 0.45),
    );

    // Aged cream dial face
    canvas.drawCircle(
      c,
      r * 0.83,
      Paint()
        ..shader = const RadialGradient(
          colors: [WoodTheme.parchmentLight, WoodTheme.parchment],
        ).createShader(Rect.fromCircle(center: c, radius: r * 0.83)),
    );

    // 12 crisp dial tick marks
    final tickPaint = Paint()
      ..color = WoodTheme.walnut.withValues(alpha: 0.55)
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 12; i++) {
      final a = (i * math.pi * 2) / 12 - math.pi / 2;
      final isMajor = i % 3 == 0;
      tickPaint.strokeWidth = isMajor ? 1.8 : 1.0;
      final p1 = Offset(
        c.dx + r * (isMajor ? 0.63 : 0.67) * math.cos(a),
        c.dy + r * (isMajor ? 0.63 : 0.67) * math.sin(a),
      );
      final p2 = Offset(
        c.dx + r * 0.77 * math.cos(a),
        c.dy + r * 0.77 * math.sin(a),
      );
      canvas.drawLine(p1, p2, tickPaint);
    }

    // Sweeping progress arc
    final arcColor = isUrgent
        ? WoodTheme.crimsonError
        : (isWarn ? const Color(0xFFD68910) : WoodTheme.brass);
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r * 0.72),
      -math.pi / 2,
      math.pi * 2 * progress.clamp(0.0, 1.0),
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.2
        ..strokeCap = StrokeCap.round
        ..color = arcColor,
    );
  }

  @override
  bool shouldRepaint(covariant _PocketWatchPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.isUrgent != isUrgent ||
      oldDelegate.isWarn != isWarn ||
      oldDelegate.pressureActive != pressureActive;
}

/// Riveted walnut wooden plaque holding an inset cream parchment label/card.
class RivetedWoodPlaque extends StatelessWidget {
  const RivetedWoodPlaque({
    super.key,
    required this.child,
    this.isHighlighted = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
  });

  final Widget child;
  final bool isHighlighted;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(13),
        image: const DecorationImage(
          image: AssetImage('assets/images/walnut_rack_texture.jpg'),
          fit: BoxFit.cover,
        ),
        border: Border.all(
          color: isHighlighted ? WoodTheme.goldGlow : WoodTheme.brassDark,
          width: isHighlighted ? 2.2 : 1.5,
        ),
        boxShadow: [
          if (isHighlighted)
            BoxShadow(
              color: WoodTheme.goldGlow.withValues(alpha: 0.45),
              blurRadius: 10,
            ),
          BoxShadow(
            color: WoodTheme.walnutDark.withValues(alpha: 0.35),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(4.5),
      child: Stack(
        children: [
          Container(
            padding: padding,
            decoration: BoxDecoration(
              color: isHighlighted
                  ? WoodTheme.oakLight
                  : WoodTheme.parchmentLight,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: WoodTheme.oakEdge.withValues(alpha: 0.7),
              ),
            ),
            child: child,
          ),
          // 4 tiny antique brass corner rivets
          const Positioned(top: 1.5, left: 1.5, child: _BrassRivet()),
          const Positioned(top: 1.5, right: 1.5, child: _BrassRivet()),
          const Positioned(bottom: 1.5, left: 1.5, child: _BrassRivet()),
          const Positioned(bottom: 1.5, right: 1.5, child: _BrassRivet()),
        ],
      ),
    );
  }
}

class _BrassRivet extends StatelessWidget {
  const _BrassRivet();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 4.5,
      height: 4.5,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [WoodTheme.goldGlow, WoodTheme.brassDark],
        ),
        border: Border.all(color: WoodTheme.walnutDark, width: 0.5),
      ),
    );
  }
}

/// Stitched cream parchment word ticket matching `HAVA` / `HALA` in `style_2_classic_wood.jpg`.
class StitchedWordTicket extends StatelessWidget {
  const StitchedWordTicket({
    super.key,
    required this.word,
    this.badgeText,
    this.badgeHighlight = false,
  });

  final String word;
  final String? badgeText;
  final bool badgeHighlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: WoodTheme.parchmentLight,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: WoodTheme.oakEdge.withValues(alpha: 0.65),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: WoodTheme.walnutDark.withValues(alpha: 0.14),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: CustomPaint(
        painter: _DashedStitchPainter(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                word,
                style: const TextStyle(
                  fontFamily: 'Georgia',
                  fontSize: 17.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 3.8,
                  color: WoodTheme.inkDark,
                ),
              ),
              if (badgeText != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 1.5,
                  ),
                  decoration: BoxDecoration(
                    color: badgeHighlight
                        ? WoodTheme.oakMid
                        : WoodTheme.parchmentDark,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: WoodTheme.oakEdge.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Text(
                    badgeText!,
                    style: const TextStyle(
                      fontFamily: 'sans-serif',
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: WoodTheme.inkMuted,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DashedStitchPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(3.5, 3.5, size.width - 7, size.height - 7),
      const Radius.circular(8),
    );
    final path = Path()..addRRect(rrect);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = WoodTheme.oakEdge.withValues(alpha: 0.55);

    for (final metric in path.computeMetrics()) {
      double dist = 0;
      const dash = 4.5;
      const gap = 3.5;
      while (dist < metric.length) {
        final end = math.min(dist + dash, metric.length);
        canvas.drawPath(metric.extractPath(dist, end), paint);
        dist += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Brass chain-link arrow connecting sequential word tickets.
class BrassChainArrow extends StatelessWidget {
  const BrassChainArrow({super.key, this.height = 18});

  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 20,
      height: height,
      child: CustomPaint(painter: _BrassChainArrowPainter()),
    );
  }
}

class _BrassChainArrowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final paint = Paint()
      ..color = WoodTheme.brassDark
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    // Top ring pin
    canvas.drawCircle(
      Offset(cx, 2.5),
      2.2,
      Paint()..color = WoodTheme.brass,
    );
    // Vertical shaft
    canvas.drawLine(
      Offset(cx, 4),
      Offset(cx, size.height - 3.5),
      paint,
    );
    // Arrowhead
    final head = Path()
      ..moveTo(cx - 4.5, size.height - 7)
      ..lineTo(cx, size.height - 2)
      ..lineTo(cx + 4.5, size.height - 7);
    canvas.drawPath(head, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Carved walnut Scrabble tile rack holding the 4 playable honey-oak letter tiles.
class WoodTileRack extends StatelessWidget {
  const WoodTileRack({
    super.key,
    required this.child,
    this.isHighlighted = false,
    this.isDoubleLetter = false,
  });

  final Widget child;
  final bool isHighlighted;
  final bool isDoubleLetter;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        image: const DecorationImage(
          image: AssetImage('assets/images/walnut_rack_texture.jpg'),
          fit: BoxFit.cover,
        ),
        border: Border.all(
          color: isDoubleLetter
              ? WoodTheme.goldGlow
              : (isHighlighted ? WoodTheme.brassLight : WoodTheme.brassDark),
          width: isDoubleLetter ? 2.6 : 2.0,
        ),
        boxShadow: [
          if (isDoubleLetter)
            BoxShadow(
              color: WoodTheme.goldGlow.withValues(alpha: 0.45),
              blurRadius: 14,
              spreadRadius: 1,
            ),
          BoxShadow(
            color: WoodTheme.walnutDark.withValues(alpha: 0.55),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(13),
          color: Colors.black.withValues(alpha: 0.16),
          border: Border.all(
            color: WoodTheme.brassLight.withValues(alpha: 0.22),
            width: 1,
          ),
        ),
        child: child,
      ),
    );
  }
}
