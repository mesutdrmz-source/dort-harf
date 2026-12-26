import 'package:material_ui/material_ui.dart';

import '../models/cloud_models.dart';
import '../models/game_result.dart';
import '../models/rank_tier.dart';
import '../services/cloud_service.dart';
import '../services/dictionary_service.dart';
import '../services/monetization_service.dart';
import '../services/sound_service.dart';
import '../services/storage_service.dart';
import '../services/turkish_utils.dart';
import '../theme/wood_theme.dart';
import '../widgets/game_illustrations.dart';
import '../widgets/how_to_play_dialog.dart';
import '../widgets/leaderboard_tab.dart';
import '../widgets/legal_doc_sheet.dart';
import '../widgets/parchment_scaffold.dart';
import '../widgets/rewarded_ad_dialog.dart';
import '../widgets/shop_tab.dart';
import 'online_lobby_screen.dart';
import 'training_game_screen.dart';

/// Main Home Screen with 4 tabs: Oyna, Sıralama, Mağaza, Profil.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.dictionary,
    required this.storage,
    required this.sound,
    this.cloud,
    this.monetization,
  });

  final DictionaryService dictionary;
  final StorageService storage;
  final SoundService sound;
  final CloudService? cloud;
  final MonetizationService? monetization;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tabIndex = 0;
  late final CloudService _cloud;
  late final MonetizationService _monetization;
  late final bool _ownsCloud;
  late final bool _ownsMonetization;

  @override
  void initState() {
    super.initState();
    _ownsCloud = widget.cloud == null;
    _cloud = widget.cloud ?? CloudService(storage: widget.storage);
    _ownsMonetization = widget.monetization == null;
    _monetization = widget.monetization ??
        MonetizationService(storage: widget.storage, cloud: _cloud);

    widget.storage.addListener(_refresh);
    _cloud.addListener(_refresh);
    _monetization.addListener(_refresh);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      if (!widget.storage.hasUsername) {
        await _showOnboardingDialog();
      }
      if (mounted && !widget.storage.hasSeenTutorial) {
        await HowToPlayDialog.show(context, sound: widget.sound);
        await widget.storage.setTutorialSeen(true);
      }
    });
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.storage.removeListener(_refresh);
    _cloud.removeListener(_refresh);
    _monetization.removeListener(_refresh);
    if (_ownsMonetization) _monetization.dispose();
    if (_ownsCloud) _cloud.dispose();
    super.dispose();
  }

  Future<void> _showOnboardingDialog() async {
    final textController = TextEditingController(
      text: widget.storage.username,
    );
    var selectedAvatarId = widget.storage.avatarId;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final selectedOption = AvatarOption.byId(selectedAvatarId);
          return AlertDialog(
            backgroundColor: WoodTheme.parchmentLight,
            insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: WoodTheme.brass, width: 2),
            ),
            title: const Text(
              'Dört Harf\'e Hoş Geldin!',
              style: TextStyle(
                fontFamily: 'Georgia',
                fontSize: 19,
                fontWeight: FontWeight.w900,
                color: WoodTheme.inkDark,
              ),
            ),
            content: SizedBox(
              width: 340,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        IllustratedAvatar(
                          avatarId: selectedAvatarId,
                          radius: 26,
                          showBrassRing: true,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Seçili Simge: ${selectedOption.label}',
                                style: const TextStyle(
                                  fontFamily: 'Georgia',
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: WoodTheme.inkDark,
                                ),
                              ),
                              const SizedBox(height: 2),
                              const Text(
                                'Kullanıcı adını yaz ve ahşap simgeni seç. Bu seçim profilinde kalıcı olarak kullanılacak.',
                                style: TextStyle(
                                  fontFamily: 'sans-serif',
                                  fontSize: 12,
                                  height: 1.35,
                                  color: WoodTheme.inkMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: textController,
                      maxLength: 18,
                      autofocus: false,
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                        hintText: 'Örn. KelimeAvcısı',
                        labelText: 'Kullanıcı Adı',
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.72),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: WoodTheme.oakEdge),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: WoodTheme.walnut,
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Profil Simgeni Seç (12 Seçenek)',
                      style: TextStyle(
                        fontFamily: 'Georgia',
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: WoodTheme.inkDark,
                      ),
                    ),
                    const SizedBox(height: 8),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: AvatarOption.all.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 4,
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 8,
                        childAspectRatio: 0.88,
                      ),
                      itemBuilder: (context, index) {
                        final opt = AvatarOption.all[index];
                        final isSelected = opt.id == selectedAvatarId;
                        return GestureDetector(
                          key: ValueKey('onboarding_avatar_${opt.id}'),
                          onTap: () {
                            widget.sound.playTileTap();
                            setDialogState(() => selectedAvatarId = opt.id);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 140),
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              color: isSelected
                                  ? WoodTheme.brass.withValues(alpha: 0.22)
                                  : Colors.transparent,
                              border: Border.all(
                                color: isSelected
                                    ? WoodTheme.goldGlow
                                    : WoodTheme.oakEdge.withValues(alpha: 0.35),
                                width: isSelected ? 2.2 : 1,
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                IllustratedAvatar(
                                  avatarId: opt.id,
                                  radius: 21,
                                  showBrassRing: isSelected,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  opt.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'sans-serif',
                                    fontSize: 9.5,
                                    fontWeight: isSelected
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    color: WoodTheme.inkDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: WoodTheme.walnut,
                    foregroundColor: WoodTheme.parchmentLight,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () async {
                    final raw = textController.text.trim();
                    await widget.storage.setAvatarId(selectedAvatarId);
                    await widget.storage
                        .setUsername(raw.isEmpty ? 'Misafir' : raw);
                    _cloud.syncProfile();
                    if (ctx.mounted) Navigator.of(ctx).pop();
                  },
                  child: const Text(
                    'Oyuna Başla',
                    style: TextStyle(
                      fontFamily: 'Georgia',
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _openHowToPlay({bool markSeen = true}) async {
    await widget.sound.playTileTap();
    if (!mounted) return;
    await HowToPlayDialog.show(context, sound: widget.sound);
    if (markSeen && !widget.storage.hasSeenTutorial) {
      await widget.storage.setTutorialSeen(true);
    }
  }

  Future<void> _watchRewardedAdFromHome() async {
    await widget.sound.playTileTap();
    if (!mounted) return;
    final result = await RewardedAdDialog.show(
      context,
      monetization: _monetization,
    );
    if (result != null && result.success) {
      await widget.sound.playJoker();
    }
  }

  Future<void> _startTraining(TrainingModeVariant variant) async {
    widget.sound.playTileTap();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TrainingGameScreen(
          dictionary: widget.dictionary,
          storage: widget.storage,
          sound: widget.sound,
          variant: variant,
          cloud: _cloud,
          monetization: _monetization,
        ),
      ),
    );
    _cloud.syncProfile();
  }

  Future<void> _openOnlineLobby(OnlineLobbyKind kind) async {
    widget.sound.playTileTap();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => OnlineLobbyScreen(
          kind: kind,
          dictionary: widget.dictionary,
          storage: widget.storage,
          sound: widget.sound,
          monetization: _monetization,
        ),
      ),
    );
    _cloud.syncProfile();
  }

  Future<void> _showDeleteAccountDialog() async {
    await widget.sound.playTileTap();
    if (!mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: WoodTheme.parchmentLight,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: WoodTheme.crimsonError, width: 2),
        ),
        title: const Row(
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: WoodTheme.crimsonError,
              size: 24,
            ),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Hesabı ve Verileri Sil?',
                style: TextStyle(
                  fontFamily: 'Georgia',
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  color: WoodTheme.inkDark,
                ),
              ),
            ),
          ],
        ),
        content: const Text(
          'Kullanıcı adın, kupaların, rütben, liderlik tablosu kayıtların, '
          'jokerlerin ve Oyun Akçesi bakiyen kalıcı olarak silinecek.\n\n'
          'Bu işlem geri alınamaz. Devam etmek istiyor musun?',
          style: TextStyle(
            fontFamily: 'sans-serif',
            fontSize: 13,
            height: 1.45,
            color: WoodTheme.inkMuted,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text(
              'Vazgeç',
              style: TextStyle(
                color: WoodTheme.walnut,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: WoodTheme.crimsonError,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Kalıcı Olarak Sil'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final msg = await _cloud.deleteAccountAndData();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 72),
          backgroundColor: WoodTheme.walnutDark,
          content: Text(
            msg,
            style: const TextStyle(color: WoodTheme.parchmentLight),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return ParchmentScaffold(
      body: Column(
        children: [
          Expanded(
            child: IndexedStack(
              index: _tabIndex,
              children: [
                _buildPlayTab(),
                _buildRanksTab(),
                _buildShopTab(),
                _buildProfileTab(),
              ],
            ),
          ),
          // Carved Walnut Bottom Navigation Dock (4 clean tabs)
          Container(
            decoration: BoxDecoration(
              color: WoodTheme.walnutDark,
              image: const DecorationImage(
                image: AssetImage('assets/images/walnut_rack_texture.jpg'),
                fit: BoxFit.cover,
              ),
              border: const Border(
                top: BorderSide(color: WoodTheme.brass, width: 2.2),
              ),
              boxShadow: [
                BoxShadow(
                  color: WoodTheme.walnutDark.withValues(alpha: 0.45),
                  blurRadius: 10,
                  offset: const Offset(0, -3),
                ),
              ],
            ),
            child: Row(
              children: [
                _NavTabItem(
                  icon: Icons.play_circle_fill_rounded,
                  label: 'Oyna',
                  selected: _tabIndex == 0,
                  onTap: () => setState(() => _tabIndex = 0),
                ),
                _NavTabItem(
                  icon: Icons.leaderboard_rounded,
                  label: 'Sıralama',
                  selected: _tabIndex == 1,
                  onTap: () => setState(() => _tabIndex = 1),
                ),
                _NavTabItem(
                  icon: Icons.storefront_rounded,
                  label: 'Mağaza',
                  selected: _tabIndex == 2,
                  onTap: () => setState(() => _tabIndex = 2),
                ),
                _NavTabItem(
                  icon: Icons.person_rounded,
                  label: 'Profil',
                  selected: _tabIndex == 3,
                  onTap: () => setState(() => _tabIndex = 3),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlayTab() {
    final today = DateTime.now();
    final dailyBest = widget.storage.dailyBestFor(today);
    final dailyWord = widget.dictionary.pickDailyStarter(today);
    final dailyLetters = TurkishUtils.lettersOf(dailyWord);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
      child: Column(
        children: [
          // Sculpted Wooden Hero Logo Plaque with 1-tap '?' tutorial button
          _HeroWordChainStage(onHelpTap: _openHowToPlay),

          const SizedBox(height: 8),

          // Horizontal Showcase Banner Illustration (compact so all cards fit on 1 screen)
          Container(
            height: 76,
            width: double.infinity,
            decoration: BoxDecoration(
              color: WoodTheme.walnutDark,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: WoodTheme.brass, width: 1.8),
              boxShadow: [
                BoxShadow(
                  color: WoodTheme.walnutDark.withValues(alpha: 0.28),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.asset(
                'assets/images/home_showcase_banner.jpg',
                width: double.infinity,
                height: 76,
                fit: BoxFit.cover,
              ),
            ),
          ),

          const SizedBox(height: 8),

          // Primary Distinct Emerald & Brass Play Plaque: Online Hızlı Maç (no truncation!)
          _QuickMatchHeroCard(
            onlineWins: widget.storage.onlineWins,
            onTap: () => _openOnlineLobby(OnlineLobbyKind.quick),
          ),

          const SizedBox(height: 8),

          // 2-Column Illustrated Mode Cards: Arkadaşla Oyna | Antreman Modu
          Row(
            children: [
              Expanded(
                child: _IllustratedModeTile(
                  artwork: const FriendRoomArt(height: 68),
                  title: 'Arkadaşla Oyna',
                  subtitle: 'Davet kodu + Rövanş',
                  badgeText: '1v1 Oda',
                  onTap: () => _openOnlineLobby(OnlineLobbyKind.friend),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _IllustratedModeTile(
                  artwork: const TrainingHourglassArt(height: 68),
                  title: 'Antreman Modu',
                  subtitle: 'Sonsuz kelime zinciri',
                  badgeText: 'Rekor: ${widget.storage.bestFreeChain}',
                  onTap: () => _startTraining(TrainingModeVariant.free),
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // Wax-Sealed "Günün Kelimesi" Parchment Envelope Card
          Container(
            decoration: BoxDecoration(
              color: WoodTheme.parchmentLight,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: WoodTheme.brassDark, width: 1.6),
              boxShadow: [
                BoxShadow(
                  color: WoodTheme.walnutDark.withValues(alpha: 0.16),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(15),
              child: InkWell(
                onTap: () => _startTraining(TrainingModeVariant.daily),
                borderRadius: BorderRadius.circular(15),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      const DailyWaxSealArt(size: 48),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Flexible(
                                  child: Text(
                                    'Günün Kelimesi',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: 'Georgia',
                                      fontSize: 15,
                                      fontWeight: FontWeight.w900,
                                      color: WoodTheme.inkDark,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: WoodTheme.walnut,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'Bugün: $dailyBest',
                                    style: const TextStyle(
                                      fontFamily: 'sans-serif',
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: WoodTheme.parchmentLight,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                for (var i = 0; i < dailyLetters.length; i++)
                                  Container(
                                    width: 26,
                                    height: 28,
                                    margin: const EdgeInsets.only(right: 5),
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(6),
                                      image: const DecorationImage(
                                        image: AssetImage(
                                          'assets/images/oak_tile_texture.jpg',
                                        ),
                                        fit: BoxFit.cover,
                                      ),
                                      border: Border.all(
                                        color: WoodTheme.oakEdge,
                                        width: 1.2,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: WoodTheme.walnutDark
                                              .withValues(alpha: 0.25),
                                          offset: const Offset(0, 2),
                                          blurRadius: 1,
                                        ),
                                      ],
                                    ),
                                    child: Text(
                                      dailyLetters[i],
                                      style: const TextStyle(
                                        fontFamily: 'Georgia',
                                        fontSize: 14,
                                        fontWeight: FontWeight.w900,
                                        color: WoodTheme.inkDark,
                                      ),
                                    ),
                                  ),
                                const SizedBox(width: 4),
                                const Flexible(
                                  child: Text(
                                    'ile yarış →',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: 'sans-serif',
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: WoodTheme.inkMuted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 8),

          // Rewarded Ad Card on Oyna Tab (Watch Ad -> Random +1 Joker)
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [WoodTheme.brassLight, WoodTheme.brass],
              ),
              border: Border.all(color: WoodTheme.walnutDark, width: 1.6),
              boxShadow: [
                BoxShadow(
                  color: WoodTheme.walnutDark.withValues(alpha: 0.22),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(15),
              child: InkWell(
                onTap: _watchRewardedAdFromHome,
                borderRadius: BorderRadius.circular(15),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: WoodTheme.walnutDark,
                          border: Border.all(
                            color: WoodTheme.goldGlow,
                            width: 1.5,
                          ),
                        ),
                        child: const Icon(
                          Icons.ondemand_video_rounded,
                          color: WoodTheme.goldGlow,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Ödüllü Reklam İzle',
                              style: TextStyle(
                                fontFamily: 'Georgia',
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                color: WoodTheme.walnutDark,
                              ),
                            ),
                            SizedBox(height: 1),
                            Text(
                              'Kısa video izle • Rastgele +1 Joker kazan',
                              style: TextStyle(
                                fontFamily: 'sans-serif',
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF422713),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: WoodTheme.walnutDark,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          '+1 Joker',
                          style: TextStyle(
                            fontFamily: 'sans-serif',
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            color: WoodTheme.goldGlow,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRanksTab() {
    return LeaderboardTab(
      storage: widget.storage,
      dictionary: widget.dictionary,
      cloud: _cloud,
      isActive: _tabIndex == 1,
      onPlayDailyWord: () => _startTraining(TrainingModeVariant.daily),
    );
  }

  Widget _buildShopTab() {
    return ShopTab(
      storage: widget.storage,
      sound: widget.sound,
      monetization: _monetization,
    );
  }

  Widget _buildProfileTab() {
    final s = widget.storage;
    final currentRank = s.currentRank;
    final nextRank = RankTier.nextTier(currentRank);
    final progress = nextRank == null
        ? 1.0
        : ((s.trophies - currentRank.minTrophies) /
                (nextRank.minTrophies - currentRank.minTrophies))
            .clamp(0.0, 1.0);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Designer Profile Header Card (Permanent Username + Styled Rank & Trophy Plaque)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: WoodTheme.parchmentLight,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: WoodTheme.brass, width: 1.9),
              boxShadow: [
                BoxShadow(
                  color: WoodTheme.walnutDark.withValues(alpha: 0.14),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    IllustratedAvatar(
                      avatarId: s.avatarId,
                      radius: 30,
                      showBrassRing: true,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.hasUsername ? s.username : 'Misafir',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Georgia',
                              fontSize: 21,
                              fontWeight: FontWeight.w900,
                              color: WoodTheme.inkDark,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Seviye ${currentRank.level} / ${RankTier.all.length}',
                            style: const TextStyle(
                              fontFamily: 'sans-serif',
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: WoodTheme.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Styled Dark Walnut Rank & Trophy Plaque
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: WoodTheme.walnutDark,
                    image: const DecorationImage(
                      image: AssetImage('assets/images/walnut_rack_texture.jpg'),
                      fit: BoxFit.cover,
                      opacity: 0.72,
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: WoodTheme.brass, width: 1.5),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: currentRank.accentColor,
                              border: Border.all(
                                color: WoodTheme.goldGlow,
                                width: 1.8,
                              ),
                            ),
                            child: Icon(
                              currentRank.icon,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'RÜTBE',
                                  style: TextStyle(
                                    fontFamily: 'sans-serif',
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.1,
                                    color: WoodTheme.parchmentDark,
                                  ),
                                ),
                                Text(
                                  currentRank.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontFamily: 'Georgia',
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w900,
                                    color: WoodTheme.goldGlow,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [WoodTheme.goldGlow, WoodTheme.brass],
                              ),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: WoodTheme.parchmentLight,
                                width: 1,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.emoji_events_rounded,
                                  size: 15,
                                  color: WoodTheme.walnutDark,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${s.trophies} Kupa',
                                  style: const TextStyle(
                                    fontFamily: 'sans-serif',
                                    fontSize: 12,
                                    fontWeight: FontWeight.w900,
                                    color: WoodTheme.walnutDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 7,
                          backgroundColor: Colors.black.withValues(alpha: 0.38),
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            WoodTheme.goldGlow,
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        nextRank != null
                            ? 'Sonraki: ${nextRank.name} (${nextRank.minTrophies} Kupa)'
                            : 'Zirve rütbeye ulaştın!',
                        style: const TextStyle(
                          fontFamily: 'sans-serif',
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: WoodTheme.parchmentDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Stats Grid (including Win Rate %)
          Row(
            children: [
              Expanded(
                child: _ProfileStatBox(
                  title: 'En Uzun Zincir',
                  value: '${s.bestFreeChain}',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ProfileStatBox(
                  title: 'Toplam Kelime',
                  value: '${s.totalWordsProduced}',
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _ProfileStatBox(
                  title: 'Online Galibiyet',
                  value: '${s.onlineWins}/${s.onlineMatches} (%${s.onlineWinRate})',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ProfileStatBox(
                  title: 'Keşfedilen TDK',
                  value:
                      '${s.discoveredWordCount}/${widget.dictionary.totalWordCount}',
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Sound & Haptics Settings
          Material(
            color: WoodTheme.parchmentLight,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: WoodTheme.oakEdge),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text(
                    'Ses Efektleri',
                    style: TextStyle(
                      fontFamily: 'sans-serif',
                      fontWeight: FontWeight.w700,
                      color: WoodTheme.inkDark,
                    ),
                  ),
                  activeThumbColor: WoodTheme.walnut,
                  value: s.soundEnabled,
                  onChanged: s.setSoundEnabled,
                ),
                const Divider(height: 1, color: WoodTheme.parchmentDark),
                SwitchListTile(
                  title: const Text(
                    'Titreşim (Haptic)',
                    style: TextStyle(
                      fontFamily: 'sans-serif',
                      fontWeight: FontWeight.w700,
                      color: WoodTheme.inkDark,
                    ),
                  ),
                  activeThumbColor: WoodTheme.walnut,
                  value: s.hapticsEnabled,
                  onChanged: s.setHapticsEnabled,
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Legal & Account Deletion Card (App Store / Google Play / KVKK)
          Material(
            color: WoodTheme.parchmentLight,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: WoodTheme.oakEdge),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(
                    Icons.help_outline_rounded,
                    color: WoodTheme.walnut,
                  ),
                  title: const Text(
                    'Nasıl Oynanır?',
                    style: TextStyle(
                      fontFamily: 'sans-serif',
                      fontWeight: FontWeight.w700,
                      color: WoodTheme.inkDark,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right_rounded,
                    color: WoodTheme.inkMuted,
                  ),
                  onTap: () => _openHowToPlay(markSeen: true),
                ),
                const Divider(height: 1, color: WoodTheme.parchmentDark),
                ListTile(
                  leading: const Icon(
                    Icons.privacy_tip_rounded,
                    color: WoodTheme.walnut,
                  ),
                  title: const Text(
                    'Gizlilik Politikası',
                    style: TextStyle(
                      fontFamily: 'sans-serif',
                      fontWeight: FontWeight.w700,
                      color: WoodTheme.inkDark,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right_rounded,
                    color: WoodTheme.inkMuted,
                  ),
                  onTap: () {
                    widget.sound.playTileTap();
                    LegalDocSheet.showPrivacyPolicy(context);
                  },
                ),
                const Divider(height: 1, color: WoodTheme.parchmentDark),
                ListTile(
                  leading: const Icon(
                    Icons.description_rounded,
                    color: WoodTheme.walnut,
                  ),
                  title: const Text(
                    'Kullanım Koşulları',
                    style: TextStyle(
                      fontFamily: 'sans-serif',
                      fontWeight: FontWeight.w700,
                      color: WoodTheme.inkDark,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right_rounded,
                    color: WoodTheme.inkMuted,
                  ),
                  onTap: () {
                    widget.sound.playTileTap();
                    LegalDocSheet.showTermsOfService(context);
                  },
                ),
                const Divider(height: 1, color: WoodTheme.parchmentDark),
                ListTile(
                  leading: const Icon(
                    Icons.delete_forever_rounded,
                    color: WoodTheme.crimsonError,
                  ),
                  title: const Text(
                    'Hesabı ve Verileri Sil',
                    style: TextStyle(
                      fontFamily: 'sans-serif',
                      fontWeight: FontWeight.w800,
                      color: WoodTheme.crimsonError,
                    ),
                  ),
                  subtitle: const Text(
                    'Tüm profil, kupa ve bulut kayıtlarını kalıcı olarak kaldırır',
                    style: TextStyle(
                      fontFamily: 'sans-serif',
                      fontSize: 11.5,
                      color: WoodTheme.inkMuted,
                    ),
                  ),
                  onTap: _showDeleteAccountDialog,
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),
          const Center(
            child: Text(
              'Dört Harf: Kelime Zinciri • v1.0.2',
              style: TextStyle(
                fontFamily: 'sans-serif',
                fontSize: 11.5,
                color: WoodTheme.inkMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroWordChainStage extends StatelessWidget {
  const _HeroWordChainStage({required this.onHelpTap});

  final VoidCallback onHelpTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: WoodTheme.walnutDark,
        image: const DecorationImage(
          image: AssetImage('assets/images/walnut_rack_texture.jpg'),
          fit: BoxFit.cover,
        ),
        border: Border.all(color: WoodTheme.brass, width: 2),
        boxShadow: [
          BoxShadow(
            color: WoodTheme.walnutDark.withValues(alpha: 0.4),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          Column(
            children: [
              // Sculpted wooden DÖRT tiles
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: ['D', 'Ö', 'R', 'T']
                    .map(
                      (ch) => Container(
                        width: 40,
                        height: 44,
                        margin: const EdgeInsets.symmetric(horizontal: 3.5),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(9),
                          color: const Color(0xFF916535),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.45),
                              offset: const Offset(0, 3),
                              blurRadius: 4,
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.only(bottom: 3.5),
                        child: Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            image: const DecorationImage(
                              image: AssetImage(
                                'assets/images/oak_tile_texture.jpg',
                              ),
                              fit: BoxFit.cover,
                            ),
                            border: Border.all(
                              color: WoodTheme.brassLight,
                              width: 1.4,
                            ),
                          ),
                          child: Text(
                            ch,
                            style: const TextStyle(
                              fontFamily: 'Georgia',
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: WoodTheme.inkDark,
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 6),
              const Text(
                'HARF  •  KELİME ZİNCİRİ',
                style: TextStyle(
                  fontFamily: 'Georgia',
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2.2,
                  color: WoodTheme.brassLight,
                ),
              ),
            ],
          ),
          Positioned(
            top: 0,
            right: 0,
            child: Tooltip(
              message: 'Nasıl Oynanır?',
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  key: const ValueKey('how_to_play_btn'),
                  onTap: onHelpTap,
                  customBorder: const CircleBorder(),
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: WoodTheme.walnutDark.withValues(alpha: 0.85),
                      border: Border.all(
                        color: WoodTheme.brassLight,
                        width: 1.4,
                      ),
                    ),
                    child: const Icon(
                      Icons.help_outline_rounded,
                      size: 18,
                      color: WoodTheme.goldGlow,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickMatchHeroCard extends StatefulWidget {
  const _QuickMatchHeroCard({
    required this.onlineWins,
    required this.onTap,
  });

  final int onlineWins;
  final VoidCallback onTap;

  @override
  State<_QuickMatchHeroCard> createState() => _QuickMatchHeroCardState();
}

class _QuickMatchHeroCardState extends State<_QuickMatchHeroCard> {
  bool _pressed = false;

  void _setPressed(bool value) {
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
        widget.onTap();
      },
      onTapCancel: () => _setPressed(false),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 3),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 80),
          transform: Matrix4.translationValues(0, offsetY, 0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: const Color(0xFF0B2217),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0B2217).withValues(alpha: 0.42),
                blurRadius: _pressed ? 4 : 10,
                offset: Offset(0, _pressed ? 2 : 4),
              ),
            ],
          ),
          padding: EdgeInsets.only(bottom: lipHeight),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(17),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF1F543A), Color(0xFF133826)],
              ),
              border: Border.all(color: WoodTheme.goldGlow, width: 2.0),
            ),
            child: Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  padding: const EdgeInsets.all(2.5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        WoodTheme.goldGlow,
                        WoodTheme.brass,
                        WoodTheme.brassDark,
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: WoodTheme.goldGlow.withValues(alpha: 0.4),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: Image.asset(
                      'assets/images/mode_quick_match.jpg',
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Online Hızlı Maç',
                        maxLines: 1,
                        style: TextStyle(
                          fontFamily: 'Georgia',
                          fontSize: 17.5,
                          fontWeight: FontWeight.w900,
                          color: WoodTheme.parchmentLight,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        '1v1 rastgele rakip • 15→10 sn hızlanan tempo',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'sans-serif',
                          fontSize: 11.5,
                          color: Color(0xFFDCECE2),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2.5,
                        ),
                        decoration: BoxDecoration(
                          color: WoodTheme.goldGlow,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.emoji_events_rounded,
                              size: 12,
                              color: WoodTheme.walnutDark,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${widget.onlineWins} Galibiyet',
                              style: const TextStyle(
                                fontFamily: 'sans-serif',
                                fontSize: 10.5,
                                fontWeight: FontWeight.w900,
                                color: WoodTheme.walnutDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [WoodTheme.goldGlow, WoodTheme.brass],
                    ),
                    border: Border.all(
                      color: WoodTheme.parchmentLight,
                      width: 1.5,
                    ),
                  ),
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    size: 24,
                    color: WoodTheme.walnutDark,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _IllustratedModeTile extends StatelessWidget {
  const _IllustratedModeTile({
    required this.artwork,
    required this.title,
    required this.subtitle,
    required this.badgeText,
    required this.onTap,
  });

  final Widget artwork;
  final String title;
  final String subtitle;
  final String badgeText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [WoodTheme.oakLight, WoodTheme.parchment],
            ),
            border: Border.all(color: WoodTheme.brassDark, width: 1.6),
            boxShadow: [
              BoxShadow(
                color: WoodTheme.walnutDark.withValues(alpha: 0.18),
                blurRadius: 7,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: artwork,
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: WoodTheme.walnut,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(
                  badgeText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'sans-serif',
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: WoodTheme.goldGlow,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Georgia',
                  fontSize: 14.5,
                  fontWeight: FontWeight.w900,
                  color: WoodTheme.inkDark,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'sans-serif',
                  fontSize: 11,
                  color: WoodTheme.inkMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileStatBox extends StatelessWidget {
  const _ProfileStatBox({required this.title, required this.value});

  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
      decoration: BoxDecoration(
        color: WoodTheme.parchmentLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: WoodTheme.oakEdge),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontFamily: 'Georgia',
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: WoodTheme.inkDark,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            style: const TextStyle(
              fontFamily: 'sans-serif',
              fontSize: 11.5,
              color: WoodTheme.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _NavTabItem extends StatelessWidget {
  const _NavTabItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 22,
                color: selected
                    ? WoodTheme.goldGlow
                    : WoodTheme.parchmentDark.withValues(alpha: 0.6),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'sans-serif',
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected
                      ? WoodTheme.goldGlow
                      : WoodTheme.parchmentDark.withValues(alpha: 0.65),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
