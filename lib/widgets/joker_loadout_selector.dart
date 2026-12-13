import 'package:material_ui/material_ui.dart';

import '../models/joker_type.dart';
import '../services/storage_service.dart';
import '../theme/wood_theme.dart';

/// Pre-match 3-joker loadout selector (pick up to 3 from the 5-joker pool).
class JokerLoadoutSelector extends StatelessWidget {
  const JokerLoadoutSelector({
    super.key,
    required this.storage,
    required this.selected,
    required this.onChanged,
  });

  final StorageService storage;
  final List<JokerType> selected;
  final ValueChanged<List<JokerType>> onChanged;

  void _toggleJoker(BuildContext context, JokerType joker) {
    final next = List<JokerType>.from(selected);
    if (next.contains(joker)) {
      next.remove(joker);
      onChanged(next);
      return;
    }

    if (storage.jokerCount(joker) <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: WoodTheme.walnut,
          behavior: SnackBarBehavior.floating,
          content: Text(
            '${joker.title} stoğun 0 — Profil & Joker sekmesinden kazanabilirsin!',
            style: const TextStyle(color: WoodTheme.parchmentLight),
          ),
        ),
      );
      return;
    }

    if (next.length >= 3) {
      // Replace the oldest selection for effortless 1-tap swapping
      next.removeAt(0);
    }
    next.add(joker);
    onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: WoodTheme.parchmentLight,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: WoodTheme.oakEdge, width: 1.6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.auto_awesome_rounded,
                size: 18,
                color: WoodTheme.brassDark,
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Maç Destesi (En Fazla 3 Joker)',
                  style: TextStyle(
                    fontFamily: 'Georgia',
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: WoodTheme.inkDark,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: WoodTheme.walnut,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${selected.length}/3',
                  style: const TextStyle(
                    fontFamily: 'sans-serif',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: WoodTheme.parchmentLight,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Maç içinde değiştirilemez; her joker maçta en fazla 1 kez kullanılır.',
            style: TextStyle(
              fontFamily: 'sans-serif',
              fontSize: 11.5,
              color: WoodTheme.inkMuted,
            ),
          ),
          const SizedBox(height: 12),

          // 5-joker wooden shelf
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: JokerType.values.map((joker) {
              final count = storage.jokerCount(joker);
              final isPicked = selected.contains(joker);
              final outOfStock = count <= 0;

              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: GestureDetector(
                    onTap: () => _toggleJoker(context, joker),
                    child: Opacity(
                      opacity: outOfStock && !isPicked ? 0.45 : 1.0,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 140),
                        padding: const EdgeInsets.symmetric(
                          vertical: 8,
                          horizontal: 4,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: isPicked
                                ? const [WoodTheme.walnutLight, WoodTheme.walnutDark]
                                : const [WoodTheme.oakLight, WoodTheme.oakMid],
                          ),
                          border: Border.all(
                            color: isPicked
                                ? WoodTheme.goldGlow
                                : WoodTheme.oakEdge,
                            width: isPicked ? 2.2 : 1.2,
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              joker.icon,
                              size: 20,
                              color: isPicked
                                  ? WoodTheme.goldGlow
                                  : WoodTheme.inkDark,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              joker.shortLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'sans-serif',
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: isPicked
                                    ? WoodTheme.parchmentLight
                                    : WoodTheme.inkDark,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'x$count',
                              style: TextStyle(
                                fontFamily: 'sans-serif',
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: isPicked
                                    ? WoodTheme.brassLight
                                    : WoodTheme.inkMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
