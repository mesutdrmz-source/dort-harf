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
      name: 'Hece Çırağı',
      minTrophies: 60,
      icon: Icons.edit_rounded,
      accentColor: Color(0xFF83684F),
    ),
    RankTier(
      level: 3,
      name: 'Harf Avcısı',
      minTrophies: 140,
      icon: Icons.search_rounded,
      accentColor: Color(0xFF8C6239),
    ),
    RankTier(
      level: 4,
      name: 'Kelime Kaşifi',
      minTrophies: 240,
      icon: Icons.explore_rounded,
      accentColor: Color(0xFF996838),
    ),
    RankTier(
      level: 5,
      name: 'Sözcük Kurdu',
      minTrophies: 360,
      icon: Icons.menu_book_rounded,
      accentColor: Color(0xFFA66E38),
    ),
    RankTier(
      level: 6,
      name: 'Zincir Örücü',
      minTrophies: 500,
      icon: Icons.link_rounded,
      accentColor: Color(0xFFAF7533),
    ),
    RankTier(
      level: 7,
      name: 'Dilbaz',
      minTrophies: 680,
      icon: Icons.record_voice_over_rounded,
      accentColor: Color(0xFFB87D2F),
    ),
    RankTier(
      level: 8,
      name: 'Kalem Erbabı',
      minTrophies: 880,
      icon: Icons.create_rounded,
      accentColor: Color(0xFFC0832D),
    ),
    RankTier(
      level: 9,
      name: 'Kelam Ustası',
      minTrophies: 1100,
      icon: Icons.history_edu_rounded,
      accentColor: Color(0xFFC98A2B),
    ),
    RankTier(
      level: 10,
      name: 'Söz Mimarı',
      minTrophies: 1350,
      icon: Icons.architecture_rounded,
      accentColor: Color(0xFFCE922A),
    ),
    RankTier(
      level: 11,
      name: 'Lügat Bekçisi',
      minTrophies: 1650,
      icon: Icons.shield_rounded,
      accentColor: Color(0xFFD2962A),
    ),
    RankTier(
      level: 12,
      name: 'Söz Üstadı',
      minTrophies: 2000,
      icon: Icons.workspace_premium_rounded,
      accentColor: Color(0xFFD69C2B),
    ),
    RankTier(
      level: 13,
      name: 'Bilge Hatip',
      minTrophies: 2400,
      icon: Icons.psychology_rounded,
      accentColor: Color(0xFFDBA02C),
    ),
    RankTier(
      level: 14,
      name: 'Söz Sultanı',
      minTrophies: 2900,
      icon: Icons.military_tech_rounded,
      accentColor: Color(0xFFDEA42D),
    ),
    RankTier(
      level: 15,
      name: 'Efsane Lügat',
      minTrophies: 3500,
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
