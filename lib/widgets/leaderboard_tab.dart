import 'package:material_ui/material_ui.dart';

import '../models/cloud_models.dart';
import '../models/rank_tier.dart';
import '../services/cloud_service.dart';
import '../services/dictionary_service.dart';
import '../services/storage_service.dart';
import '../theme/wood_theme.dart';
import 'game_illustrations.dart';

enum _BoardView { global, weekly, daily, ranks }

/// Phase 3 Sıralama Tab: Global, Weekly, Daily Word leaderboards + 15-tier Rank Road.
class LeaderboardTab extends StatefulWidget {
  const LeaderboardTab({
    super.key,
    required this.storage,
    required this.dictionary,
    required this.cloud,
    required this.onPlayDailyWord,
    this.isActive = true,
  });

  final StorageService storage;
  final DictionaryService dictionary;
  final CloudService cloud;
  final VoidCallback onPlayDailyWord;
  final bool isActive;

  @override
  State<LeaderboardTab> createState() => _LeaderboardTabState();
}

class _LeaderboardTabState extends State<LeaderboardTab> {
  _BoardView _selectedView = _BoardView.global;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.isActive) _loadCurrentBoard(forceSync: true);
    });
  }

  @override
  void didUpdateWidget(covariant LeaderboardTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isActive && widget.isActive) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadCurrentBoard(forceSync: true);
      });
    }
  }

  LeaderboardKind? get _activeKind {
    switch (_selectedView) {
      case _BoardView.global:
        return LeaderboardKind.global;
      case _BoardView.weekly:
        return LeaderboardKind.weekly;
      case _BoardView.daily:
        return LeaderboardKind.daily;
      case _BoardView.ranks:
        return null;
    }
  }

  Future<void> _loadCurrentBoard({bool forceSync = false}) async {
    final kind = _activeKind;
    if (kind == null) return;
    if (mounted) setState(() => _loading = true);
    if (forceSync || !widget.cloud.serverReachable) {
      await widget.cloud.syncProfile();
    }
    await widget.cloud.fetchLeaderboard(kind);
    if (mounted) setState(() => _loading = false);
  }

  void _selectView(_BoardView view) {
    if (_selectedView == view) return;
    setState(() => _selectedView = view);
    if (view != _BoardView.ranks) {
      _loadCurrentBoard(forceSync: view == _BoardView.daily);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Top Header + 4-way Pill Switcher
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Sıralama & Rütbeler',
                      style: TextStyle(
                        fontFamily: 'Georgia',
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                        color: WoodTheme.inkDark,
                      ),
                    ),
                  ),
                  if (_selectedView != _BoardView.ranks)
                    IconButton(
                      tooltip: 'Yenile',
                      onPressed: _loading
                          ? null
                          : () => _loadCurrentBoard(forceSync: true),
                      icon: _loading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: WoodTheme.walnut,
                              ),
                            )
                          : const Icon(
                              Icons.refresh_rounded,
                              color: WoodTheme.walnut,
                            ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _PillTab(
                      label: 'Genel',
                      icon: Icons.public_rounded,
                      selected: _selectedView == _BoardView.global,
                      onTap: () => _selectView(_BoardView.global),
                    ),
                    const SizedBox(width: 6),
                    _PillTab(
                      label: 'Haftalık',
                      icon: Icons.calendar_view_week_rounded,
                      selected: _selectedView == _BoardView.weekly,
                      onTap: () => _selectView(_BoardView.weekly),
                    ),
                    const SizedBox(width: 6),
                    _PillTab(
                      label: 'Günün Kelimesi',
                      icon: Icons.today_rounded,
                      selected: _selectedView == _BoardView.daily,
                      onTap: () => _selectView(_BoardView.daily),
                    ),
                    const SizedBox(width: 6),
                    _PillTab(
                      label: 'Rütbeler',
                      icon: Icons.military_tech_rounded,
                      selected: _selectedView == _BoardView.ranks,
                      onTap: () => _selectView(_BoardView.ranks),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _selectedView == _BoardView.ranks
              ? _buildRanksRoad()
              : _buildLeaderboardContent(),
        ),
      ],
    );
  }

  Widget _buildLeaderboardContent() {
    final kind = _activeKind!;
    final payload = widget.cloud.cachedLeaderboard(kind);
    final entries = payload?.entries ?? const [];
    final myEntry = payload?.myEntry;
    final dailyWord = widget.dictionary.pickDailyStarter(DateTime.now());

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
      children: [
        // Daily Word Highlight Banner when on Daily tab
        if (kind == LeaderboardKind.daily) ...[
          Container(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [WoodTheme.walnutLight, WoodTheme.walnutDark],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: WoodTheme.brassLight, width: 1.8),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'BUGÜNÜN BAŞLANGIÇ KELİMESİ',
                        style: TextStyle(
                          fontFamily: 'sans-serif',
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                          color: WoodTheme.brassLight,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        dailyWord,
                        style: const TextStyle(
                          fontFamily: 'Georgia',
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 4,
                          color: WoodTheme.parchmentLight,
                        ),
                      ),
                      Text(
                        'Bugünkü rekorun: ${widget.storage.dailyBestFor(DateTime.now())} kelime',
                        style: TextStyle(
                          fontFamily: 'sans-serif',
                          fontSize: 12,
                          color: WoodTheme.parchmentLight.withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: WoodTheme.brass,
                    foregroundColor: WoodTheme.walnutDark,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: widget.onPlayDailyWord,
                  child: const Text(
                    'Oyna',
                    style: TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
              ],
            ),
          ),
        ],

        // My Standing Card
        if (myEntry != null) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: WoodTheme.oakLight,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: WoodTheme.brass, width: 2),
            ),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: WoodTheme.walnut,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '#${myEntry.rank}',
                    style: const TextStyle(
                      fontFamily: 'sans-serif',
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: WoodTheme.goldGlow,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Senin Sıran',
                        style: TextStyle(
                          fontFamily: 'sans-serif',
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: WoodTheme.inkMuted,
                        ),
                      ),
                      Text(
                        myEntry.username,
                        style: const TextStyle(
                          fontFamily: 'Georgia',
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: WoodTheme.inkDark,
                        ),
                      ),
                    ],
                  ),
                ),
                _ScoreChip(kind: kind, score: myEntry.score, highlight: true),
              ],
            ),
          ),
        ],

        // Period + Source Caption
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  kind == LeaderboardKind.global
                      ? 'Tüm Zamanlar Kupa Liderleri'
                      : (kind == LeaderboardKind.weekly
                          ? 'Haftalık Kupa Yarışı (${payload?.periodKey ?? ''})'
                          : 'Günün Kelimesi En Uzun Zincirler'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'sans-serif',
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: WoodTheme.inkMuted,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: WoodTheme.parchmentDark,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  payload?.source == 'supabase'
                      ? 'Bulut'
                      : (payload?.source == 'local' ? 'Canlı' : 'Çevrimdışı'),
                  style: const TextStyle(
                    fontFamily: 'sans-serif',
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: WoodTheme.walnut,
                  ),
                ),
              ),
            ],
          ),
        ),

        if (_loading && entries.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: CircularProgressIndicator(color: WoodTheme.walnut),
            ),
          )
        else if (entries.isEmpty)
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: WoodTheme.parchmentLight,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: WoodTheme.oakEdge),
            ),
            child: const Text(
              'Bu kategoride henüz skor yok. İlk sıraya yerleşmek için hemen bir el oyna!',
              textAlign: TextAlign.center,
              style: TextStyle(color: WoodTheme.inkMuted),
            ),
          )
        else ...[
          if (entries.length >= 3) ...[
            _LeaderboardPodium(
              topThree: entries.take(3).toList(),
              kind: kind,
              myUserId: widget.storage.playerId,
            ),
            const SizedBox(height: 12),
            ...entries.skip(3).map((entry) {
              final isMe = entry.userId == widget.storage.playerId;
              return _LeaderboardRow(
                entry: entry,
                kind: kind,
                isMe: isMe,
              );
            }),
          ] else
            ...entries.map((entry) {
              final isMe = entry.userId == widget.storage.playerId;
              return _LeaderboardRow(
                entry: entry,
                kind: kind,
                isMe: isMe,
              );
            }),
        ],
      ],
    );
  }

  Widget _buildRanksRoad() {
    final current = widget.storage.currentRank;
    final next = RankTier.nextTier(current);
    final progress = next == null
        ? 1.0
        : ((widget.storage.trophies - current.minTrophies) /
                (next.minTrophies - current.minTrophies))
            .clamp(0.0, 1.0);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
      children: [
        // Current Rank Progress Banner
        Container(
          padding: const EdgeInsets.all(14),
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            color: WoodTheme.parchmentLight,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: WoodTheme.walnut, width: 1.8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: current.accentColor,
                    child: Icon(current.icon, color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          current.name,
                          style: const TextStyle(
                            fontFamily: 'Georgia',
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: WoodTheme.inkDark,
                          ),
                        ),
                        Text(
                          next != null
                              ? '${widget.storage.trophies} / ${next.minTrophies} Kupa → ${next.name}'
                              : '${widget.storage.trophies} Kupa — Zirve Rütbe!',
                          style: const TextStyle(
                            fontFamily: 'sans-serif',
                            fontSize: 12,
                            color: WoodTheme.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  backgroundColor: WoodTheme.parchmentDark,
                  valueColor: AlwaysStoppedAnimation<Color>(current.accentColor),
                ),
              ),
            ],
          ),
        ),

        ...RankTier.all.map((tier) {
          final isCurrent = tier.level == current.level;
          final isUnlocked = widget.storage.trophies >= tier.minTrophies;
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: isCurrent ? WoodTheme.oakLight : WoodTheme.parchmentLight,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isCurrent ? WoodTheme.brass : WoodTheme.oakEdge,
                width: isCurrent ? 2.2 : 1.2,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isUnlocked
                        ? tier.accentColor
                        : WoodTheme.parchmentDark,
                    border: Border.all(
                      color: WoodTheme.parchmentLight,
                      width: 2,
                    ),
                  ),
                  child: Icon(
                    tier.icon,
                    color: isUnlocked ? Colors.white : WoodTheme.inkMuted,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${tier.level}. ${tier.name}',
                        style: const TextStyle(
                          fontFamily: 'Georgia',
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: WoodTheme.inkDark,
                        ),
                      ),
                      Text(
                        '${tier.minTrophies}+ Kupa',
                        style: const TextStyle(
                          fontFamily: 'sans-serif',
                          fontSize: 12,
                          color: WoodTheme.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isCurrent)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: WoodTheme.walnut,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'Mevcut',
                      style: TextStyle(
                        fontFamily: 'sans-serif',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: WoodTheme.parchmentLight,
                      ),
                    ),
                  )
                else if (isUnlocked)
                  const Icon(
                    Icons.check_circle_rounded,
                    color: WoodTheme.forestSuccess,
                    size: 20,
                  ),
              ],
            ),
          );
        }),
      ],
    );
  }
}

class _PillTab extends StatelessWidget {
  const _PillTab({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? WoodTheme.walnut : WoodTheme.parchmentLight,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? WoodTheme.brassLight : WoodTheme.oakEdge,
            width: selected ? 1.6 : 1.1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15,
              color: selected ? WoodTheme.goldGlow : WoodTheme.inkMuted,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'sans-serif',
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: selected ? WoodTheme.parchmentLight : WoodTheme.inkDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LeaderboardRow extends StatelessWidget {
  const _LeaderboardRow({
    required this.entry,
    required this.kind,
    required this.isMe,
  });

  final LeaderboardEntry entry;
  final LeaderboardKind kind;
  final bool isMe;

  Color get _medalColor {
    switch (entry.rank) {
      case 1:
        return const Color(0xFFD4AF37); // Gold
      case 2:
        return const Color(0xFF9EA7B0); // Silver
      case 3:
        return const Color(0xFFB87333); // Bronze
      default:
        return WoodTheme.parchmentDark;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isTop3 = entry.rank >= 1 && entry.rank <= 3;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isMe ? WoodTheme.oakLight : WoodTheme.parchmentLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isMe
              ? WoodTheme.brass
              : (isTop3 ? _medalColor.withValues(alpha: 0.7) : WoodTheme.oakEdge),
          width: isMe ? 2 : 1.2,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _medalColor,
            ),
            child: Text(
              '${entry.rank}',
              style: TextStyle(
                fontFamily: 'sans-serif',
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: isTop3 ? Colors.white : WoodTheme.inkDark,
              ),
            ),
          ),
          const SizedBox(width: 10),
          IllustratedAvatar(
            avatarId: entry.avatarId,
            radius: 17,
            showBrassRing: isTop3 || isMe,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        entry.username,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Georgia',
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: WoodTheme.inkDark,
                        ),
                      ),
                    ),
                    if (isMe) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: WoodTheme.walnut,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'Sen',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: WoodTheme.parchmentLight,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                Text(
                  kind == LeaderboardKind.daily
                      ? entry.rankName
                      : '${entry.rankName} • ${entry.wins} Galibiyet',
                  style: const TextStyle(
                    fontFamily: 'sans-serif',
                    fontSize: 11.5,
                    color: WoodTheme.inkMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _ScoreChip(kind: kind, score: entry.score, highlight: isTop3),
        ],
      ),
    );
  }
}

class _ScoreChip extends StatelessWidget {
  const _ScoreChip({
    required this.kind,
    required this.score,
    this.highlight = false,
  });

  final LeaderboardKind kind;
  final int score;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final isDaily = kind == LeaderboardKind.daily;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: highlight ? WoodTheme.walnut : WoodTheme.oakMid,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: highlight ? WoodTheme.brassLight : WoodTheme.oakEdge,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isDaily
                ? Icons.local_fire_department_rounded
                : Icons.emoji_events_rounded,
            size: 14,
            color: highlight ? WoodTheme.goldGlow : WoodTheme.walnut,
          ),
          const SizedBox(width: 4),
          Text(
            '$score',
            style: TextStyle(
              fontFamily: 'sans-serif',
              fontSize: 13,
              fontWeight: FontWeight.w900,
              color: highlight ? WoodTheme.parchmentLight : WoodTheme.inkDark,
            ),
          ),
        ],
      ),
    );
  }
}

class _LeaderboardPodium extends StatelessWidget {
  const _LeaderboardPodium({
    required this.topThree,
    required this.kind,
    required this.myUserId,
  });

  final List<LeaderboardEntry> topThree;
  final LeaderboardKind kind;
  final String myUserId;

  @override
  Widget build(BuildContext context) {
    final first = topThree[0];
    final second = topThree[1];
    final third = topThree[2];

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 14, 10, 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: WoodTheme.walnutDark,
        image: const DecorationImage(
          image: AssetImage('assets/images/walnut_rack_texture.jpg'),
          fit: BoxFit.cover,
        ),
        border: Border.all(color: WoodTheme.brass, width: 1.8),
        boxShadow: [
          BoxShadow(
            color: WoodTheme.walnutDark.withValues(alpha: 0.35),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: _PodiumPedestal(
              entry: second,
              place: 2,
              pedestalHeight: 62,
              medalColor: const Color(0xFFD0D7DE),
              kind: kind,
              isMe: second.userId == myUserId,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: _PodiumPedestal(
              entry: first,
              place: 1,
              pedestalHeight: 80,
              medalColor: WoodTheme.goldGlow,
              kind: kind,
              isMe: first.userId == myUserId,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: _PodiumPedestal(
              entry: third,
              place: 3,
              pedestalHeight: 50,
              medalColor: const Color(0xFFCD7F32),
              kind: kind,
              isMe: third.userId == myUserId,
            ),
          ),
        ],
      ),
    );
  }
}

class _PodiumPedestal extends StatelessWidget {
  const _PodiumPedestal({
    required this.entry,
    required this.place,
    required this.pedestalHeight,
    required this.medalColor,
    required this.kind,
    required this.isMe,
  });

  final LeaderboardEntry entry;
  final int place;
  final double pedestalHeight;
  final Color medalColor;
  final LeaderboardKind kind;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    final isFirst = place == 1;
    final isDaily = kind == LeaderboardKind.daily;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isFirst)
          const Icon(
            Icons.workspace_premium_rounded,
            size: 22,
            color: WoodTheme.goldGlow,
          )
        else
          const SizedBox(height: 12),
        const SizedBox(height: 2),
        IllustratedAvatar(
          avatarId: entry.avatarId,
          radius: isFirst ? 23 : 18,
          showBrassRing: true,
        ),
        const SizedBox(height: 5),
        Text(
          entry.username,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Georgia',
            fontSize: isFirst ? 13 : 11.5,
            fontWeight: FontWeight.w900,
            color: isMe ? WoodTheme.goldGlow : WoodTheme.parchmentLight,
          ),
        ),
        const SizedBox(height: 5),
        Container(
          width: double.infinity,
          height: pedestalHeight,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: isFirst
                  ? const [WoodTheme.brassLight, WoodTheme.brassDark]
                  : const [WoodTheme.oakMid, WoodTheme.oakEdge],
            ),
            border: Border.all(
              color: medalColor,
              width: isFirst ? 1.8 : 1.2,
            ),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '#$place',
                  style: TextStyle(
                    fontFamily: 'Georgia',
                    fontSize: isFirst ? 16 : 13,
                    fontWeight: FontWeight.w900,
                    height: 1.05,
                    color: WoodTheme.walnutDark,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isDaily
                          ? Icons.local_fire_department_rounded
                          : Icons.emoji_events_rounded,
                      size: 11,
                      color: WoodTheme.walnutDark,
                    ),
                    const SizedBox(width: 2),
                    Text(
                      '${entry.score}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'sans-serif',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w900,
                        height: 1.05,
                        color: WoodTheme.walnutDark,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
