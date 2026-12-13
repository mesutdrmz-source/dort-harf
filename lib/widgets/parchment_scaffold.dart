import 'package:material_ui/material_ui.dart';

import '../theme/wood_theme.dart';
import 'wood_craft_widgets.dart';

/// Full-screen warm walnut tabletop holding an aged cream parchment sheet
/// with classic book-corner filigree matching `docs/style_2_classic_wood.jpg`.
class ParchmentScaffold extends StatelessWidget {
  const ParchmentScaffold({
    super.key,
    required this.body,
    this.bottomNavigationBar,
  });

  final Widget body;
  final Widget? bottomNavigationBar;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: WoodTheme.walnutDark,
      bottomNavigationBar: bottomNavigationBar,
      body: Container(
        decoration: const BoxDecoration(
          color: WoodTheme.walnutDark,
          image: DecorationImage(
            image: AssetImage('assets/images/walnut_table_bg.jpg'),
            fit: BoxFit.cover,
          ),
        ),
        child: Container(
          // Gentle warm vignette around tabletop outer perimeter
          decoration: BoxDecoration(
            gradient: RadialGradient(
              radius: 1.05,
              colors: [
                Colors.transparent,
                Colors.black.withValues(alpha: 0.34),
              ],
            ),
          ),
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Container(
                  margin: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: WoodTheme.parchment,
                    borderRadius: BorderRadius.circular(20),
                    image: const DecorationImage(
                      image: AssetImage('assets/images/parchment_paper_bg.jpg'),
                      fit: BoxFit.cover,
                    ),
                    border: Border.all(
                      color: WoodTheme.brassDark.withValues(alpha: 0.7),
                      width: 2.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.55),
                        blurRadius: 18,
                        offset: const Offset(0, 7),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: IgnorePointer(
                            child: CustomPaint(
                              painter: OrnateParchmentFramePainter(),
                            ),
                          ),
                        ),
                        Positioned.fill(child: body),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
