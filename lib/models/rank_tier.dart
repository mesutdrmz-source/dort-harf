import 'package:material_ui/material_ui.dart';

/// "Söz & Ustalık" 7-tier Turkish rank ladder.
class RankTier {
  const RankTier({
    required this.level,
    required this.name,
    required this.minTrophies,
    required this.icon,
    required this.accentColor,
  });

  final int level;
  final String name;
  final int minTrophies;
  final IconData icon;
  final Color accentColor;

  static const List<RankTier> all = [
    RankTier(
      level: 1,
      name: 'Acemi',
      minTrophies: 0,
      icon: Icons.eco_rounded,
      accentColor: Color(0xFF7D6B5D),
    ),
    RankTier(
      level: 2,
      name: 'Harf Avcısı',
      minTrophies: 100,
      icon: Icons.search_rounded,
      accentColor: Color(0xFF8C6239),
    ),
    RankTier(
      level: 3,
      name: 'Sözcük Kurdu',
      minTrophies: 250,
      icon: Icons.menu_book_rounded,
      accentColor: Color(0xFFA66E38),
    ),
    RankTier(
      level: 4,
      name: 'Dilbaz',
      minTrophies: 500,
      icon: Icons.record_voice_over_rounded,
      accentColor: Color(0xFFB87D2F),
    ),
    RankTier(
      level: 5,
      name: 'Kelam Ustası',
      minTrophies: 900,
      icon: Icons.history_edu_rounded,
      accentColor: Color(0xFFC98A2B),
    ),
    RankTier(
      level: 6,
      name: 'Söz Üstadı',
      minTrophies: 1400,
      icon: Icons.workspace_premium_rounded,
      accentColor: Color(0xFFD49A2A),
    ),
    RankTier(
      level: 7,
      name: 'Efsane Lügat',
      minTrophies: 2100,
      icon: Icons.auto_stories_rounded,
      accentColor: Color(0xFFE0A82E),
    ),
  ];

  static RankTier fromTrophies(int trophies) {
    RankTier current = all.first;
    for (final tier in all) {
      if (trophies >= tier.minTrophies) {
        current = tier;
      }
    }
    return current;
  }

  static RankTier? nextTier(RankTier current) {
    final idx = all.indexWhere((t) => t.level == current.level);
    if (idx < 0 || idx + 1 >= all.length) return null;
    return all[idx + 1];
  }
}
