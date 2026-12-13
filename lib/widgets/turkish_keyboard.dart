import 'package:material_ui/material_ui.dart';

import '../services/turkish_utils.dart';
import '../theme/wood_theme.dart';

/// Custom tactile Turkish QWERTY keyboard framed in walnut wood & antique brass,
/// matching `docs/style_2_classic_wood.jpg`.
class TurkishKeyboard extends StatelessWidget {
  const TurkishKeyboard({
    super.key,
    required this.onLetterTap,
    required this.onClearTap,
    this.enabled = true,
  });

  final ValueChanged<String> onLetterTap;
  final VoidCallback onClearTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 9, 6, 10),
      decoration: BoxDecoration(
        color: WoodTheme.walnut,
        image: const DecorationImage(
          image: AssetImage('assets/images/walnut_rack_texture.jpg'),
          fit: BoxFit.cover,
        ),
        border: const Border(
          top: BorderSide(color: WoodTheme.brass, width: 2.5),
        ),
        boxShadow: [
          BoxShadow(
            color: WoodTheme.walnutDark.withValues(alpha: 0.38),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: Opacity(
        opacity: enabled ? 1.0 : 0.48,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildRow(TurkishUtils.qwertyRows[0], horizontalPad: 0),
            const SizedBox(height: 6),
            _buildRow(TurkishUtils.qwertyRows[1], horizontalPad: 8),
            const SizedBox(height: 6),
            _buildBottomRow(TurkishUtils.qwertyRows[2]),
          ],
        ),
      ),
    );
  }

  Widget _buildRow(List<String> keys, {required double horizontalPad}) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: horizontalPad),
      child: Row(
        children: keys
            .map(
              (k) => Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: _KeyButton(
                    label: k,
                    onTap: enabled ? () => onLetterTap(k) : null,
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  Widget _buildBottomRow(List<String> keys) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Row(
        children: [
          ...keys.map(
            (k) => Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: _KeyButton(
                  label: k,
                  onTap: enabled ? () => onLetterTap(k) : null,
                ),
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.only(left: 4, right: 2),
              child: _KeyButton(
                icon: Icons.backspace_outlined,
                isAction: true,
                onTap: enabled ? onClearTap : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _KeyButton extends StatelessWidget {
  const _KeyButton({
    this.label,
    this.icon,
    this.isAction = false,
    required this.onTap,
  });

  final String? label;
  final IconData? icon;
  final bool isAction;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          height: 44,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            color: isAction ? WoodTheme.walnutDark : WoodTheme.oakDark,
          ),
          padding: const EdgeInsets.only(bottom: 3),
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(7),
              image: isAction
                  ? const DecorationImage(
                      image: AssetImage('assets/images/walnut_rack_texture.jpg'),
                      fit: BoxFit.cover,
                    )
                  : DecorationImage(
                      image: const AssetImage('assets/images/oak_tile_texture.jpg'),
                      fit: BoxFit.cover,
                      colorFilter: ColorFilter.mode(
                        WoodTheme.parchmentLight.withValues(alpha: 0.62),
                        BlendMode.srcATop,
                      ),
                    ),
              border: Border.all(
                color: isAction ? WoodTheme.brassDark : WoodTheme.oakEdge,
                width: 1.1,
              ),
            ),
            child: Center(
              child: icon != null
                  ? Icon(
                      icon,
                      size: 18,
                      color: WoodTheme.parchmentLight,
                    )
                  : Text(
                      label ?? '',
                      style: const TextStyle(
                        fontFamily: 'Georgia',
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: WoodTheme.inkDark,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
