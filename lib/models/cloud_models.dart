import 'package:material_ui/material_ui.dart';

import 'joker_type.dart';

enum LeaderboardKind {
  global('global', 'Genel'),
  weekly('weekly', 'Haftalık'),
  daily('daily', 'Günün Kelimesi');

  const LeaderboardKind(this.apiValue, this.label);
  final String apiValue;
  final String label;
}

class AvatarOption {
  const AvatarOption({
    required this.id,
    required this.label,
    required this.icon,
    required this.color,
  });

  final String id;
  final String label;
  final IconData icon;
  final Color color;

  static const List<AvatarOption> all = [
    AvatarOption(
      id: 'quill',
      label: 'Tüy Kalem',
      icon: Icons.edit_note_rounded,
      color: Color(0xFF6B4226),
    ),
    AvatarOption(
      id: 'tile',
      label: 'Ahşap Taş',
      icon: Icons.grid_view_rounded,
      color: Color(0xFF8B5A2B),
    ),
    AvatarOption(
      id: 'oak',
      label: 'Meşe',
      icon: Icons.eco_rounded,
      color: Color(0xFF3E6B48),
    ),
    AvatarOption(
      id: 'compass',
      label: 'Pusula',
      icon: Icons.explore_rounded,
      color: Color(0xFF3B5C7A),
    ),
    AvatarOption(
      id: 'trophy',
      label: 'Kupa',
      icon: Icons.emoji_events_rounded,
      color: Color(0xFFB8860B),
    ),
    AvatarOption(
      id: 'book',
      label: 'Lügat',
      icon: Icons.menu_book_rounded,
      color: Color(0xFF7A3E48),
    ),
    AvatarOption(
      id: 'owl',
      label: 'Baykuş',
      icon: Icons.psychology_alt_rounded,
      color: Color(0xFF5D4037),
    ),
    AvatarOption(
      id: 'crown',
      label: 'Taç',
      icon: Icons.workspace_premium_rounded,
      color: Color(0xFF8B1E24),
    ),
    AvatarOption(
      id: 'hourglass',
      label: 'Kum Saati',
      icon: Icons.hourglass_bottom_rounded,
      color: Color(0xFF9C662C),
    ),
    AvatarOption(
      id: 'lantern',
      label: 'Fener',
      icon: Icons.light_mode_rounded,
      color: Color(0xFF6E502B),
    ),
    AvatarOption(
      id: 'key',
      label: 'Anahtar',
      icon: Icons.vpn_key_rounded,
      color: Color(0xFF1F4E35),
    ),
    AvatarOption(
      id: 'scroll',
      label: 'Parşömen',
      icon: Icons.history_edu_rounded,
      color: Color(0xFF6B3E26),
    ),
  ];

  static AvatarOption byId(String id) {
    for (final option in all) {
      if (option.id == id) return option;
    }
    return all.first;
  }
}

class LeaderboardEntry {
  const LeaderboardEntry({
    required this.rank,
    required this.userId,
    required this.username,
    required this.avatarId,
    required this.rankName,
    required this.score,
    required this.trophies,
    required this.wins,
    required this.matches,
  });

  final int rank;
  final String userId;
  final String username;
  final String avatarId;
  final String rankName;
  final int score;
  final int trophies;
  final int wins;
  final int matches;

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) {
    return LeaderboardEntry(
      rank: (json['rank'] as num?)?.toInt() ?? 0,
      userId: (json['userId'] as String?) ?? '',
      username: (json['username'] as String?) ?? 'Misafir',
      avatarId: (json['avatarId'] as String?) ?? 'quill',
      rankName: (json['rankName'] as String?) ?? 'Acemi',
      score: (json['score'] as num?)?.toInt() ?? 0,
      trophies: (json['trophies'] as num?)?.toInt() ?? 0,
      wins: (json['wins'] as num?)?.toInt() ?? 0,
      matches: (json['matches'] as num?)?.toInt() ?? 0,
    );
  }
}

class LeaderboardPayload {
  const LeaderboardPayload({
    required this.kind,
    required this.periodKey,
    required this.entries,
    required this.myEntry,
    required this.source,
  });

  final LeaderboardKind kind;
  final String periodKey;
  final List<LeaderboardEntry> entries;
  final LeaderboardEntry? myEntry;
  final String source; // 'supabase' | 'local' | 'offline'

  factory LeaderboardPayload.fromJson(
    LeaderboardKind kind,
    Map<String, dynamic> json,
  ) {
    final rawEntries = (json['entries'] as List<dynamic>? ?? const []);
    final myRaw = json['myEntry'] as Map<String, dynamic>?;
    return LeaderboardPayload(
      kind: kind,
      periodKey: (json['periodKey'] as String?) ?? '',
      entries: rawEntries
          .whereType<Map<String, dynamic>>()
          .map(LeaderboardEntry.fromJson)
          .toList(),
      myEntry: myRaw != null ? LeaderboardEntry.fromJson(myRaw) : null,
      source: (json['source'] as String?) ?? 'local',
    );
  }
}

class AkcePackProduct {
  const AkcePackProduct({
    required this.id,
    required this.title,
    required this.akceAmount,
    required this.priceLabel,
    required this.imageAsset,
    this.badge,
    this.isHighlighted = false,
    this.isLiveStorePrice = false,
  });

  final String id;
  final String title;
  final int akceAmount;
  final String priceLabel;
  final String imageAsset;
  final String? badge;
  final bool isHighlighted;
  final bool isLiveStorePrice;
}

class RewardGrantResult {
  const RewardGrantResult({
    required this.success,
    required this.message,
    this.grantedJokers = const {},
    this.akceGranted = 0,
    this.isSimulated = false,
  });

  final bool success;
  final String message;
  final Map<JokerType, int> grantedJokers;
  final int akceGranted;
  final bool isSimulated;
}
