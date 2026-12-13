import 'package:material_ui/material_ui.dart';

import '../models/cloud_models.dart';
import '../models/game_result.dart';
import '../services/cloud_service.dart';
import '../services/dictionary_service.dart';
import '../services/monetization_service.dart';
import '../services/sound_service.dart';
import '../services/storage_service.dart';
import '../services/turkish_utils.dart';
import '../theme/wood_theme.dart';
import '../widgets/game_illustrations.dart';
import '../widgets/leaderboard_tab.dart';
import '../widgets/legal_doc_sheet.dart';
import '../widgets/parchment_scaffold.dart';
import '../widgets/shop_tab.dart';
import '../widgets/wood_craft_widgets.dart';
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

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!widget.storage.hasUsername && mounted) {
        _showUsernameDialog(isInitial: true);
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

  Future<void> _showUsernameDialog({required bool isInitial}) async {
    final textController = TextEditingController(
      text: widget.storage.username,
    );
    await showDialog<void>(
      context: context,
      barrierDismissible: !isInitial,
      builder: (ctx) => AlertDialog(
        backgroundColor: WoodTheme.parchmentLight,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: WoodTheme.brass, width: 2),
        ),
        title: const Text(
          'Dört Harf\'e Hoş Geldin!',
          style: TextStyle(
            fontFamily: 'Georgia',
            fontWeight: FontWeight.w800,
            color: WoodTheme.inkDark,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Sana nasıl hitap edelim? İstediğin zaman profilinden değiştirebilirsin.',
              style: TextStyle(
                fontFamily: 'sans-serif',
                fontSize: 13.5,
                color: WoodTheme.inkMuted,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: textController,
              maxLength: 18,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                hintText: 'Örn. KelimeAvcısı',
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.7),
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
          ],
        ),
        actions: [
          if (!isInitial)
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Vazgeç',
                  style: TextStyle(color: WoodTheme.inkMuted)),
            ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: WoodTheme.walnut,
              foregroundColor: WoodTheme.parchmentLight,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () async {
              final raw = textController.text.trim();
              await widget.storage.setUsername(raw.isEmpty ? 'Misafir' : raw);
              _cloud.syncProfile();
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: Text(isInitial ? 'Oyuna Başla' : 'Kaydet'),
          ),
        ],
      ),
    );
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
        ),
      ),
    );
    _cloud.syncProfile();
  }

  Future<void> _showServerUrlDialog() async {
    final ctrl = TextEditingController(text: widget.storage.serverUrl);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: WoodTheme.parchmentLight,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: WoodTheme.brass, width: 2),
        ),
        title: const Text(
          'Online Sunucu Adresi',
          style: TextStyle(
            fontFamily: 'Georgia',
            fontWeight: FontWeight.w800,
            color: WoodTheme.inkDark,
          ),
        ),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            hintText: 'https://dort-harf-server.onrender.com',
            labelText: 'Sunucu URL',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Vazgeç'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: WoodTheme.walnut,
              foregroundColor: WoodTheme.parchmentLight,
            ),
            onPressed: () async {
              await widget.storage.setServerUrl(ctrl.text);
              _cloud.syncProfile();
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
  }

  Future<void> _linkCloudAccount(String provider) async {
    await widget.sound.playTileTap();
    final msg = await _cloud.linkAccount(provider);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          backgroundColor: WoodTheme.walnut,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 72),
          content: Text(
            msg,
            style: const TextStyle(color: WoodTheme.parchmentLight),
          ),
        ),
      );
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
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 18),
      child: Column(
        children: [
          // Sculpted Wooden Hero Logo Plaque
          const _HeroWordChainStage(),

          const SizedBox(height: 14),

          // Primary 3D Tactile Play Plaque: Online Hızlı Maç (Nano Banana art)
          TactileWoodButton(
            onTap: () => _openOnlineLobby(OnlineLobbyKind.quick),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            borderRadius: 18,
            child: Row(
              children: [
                Container(
                  width: 58,
                  height: 58,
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
                        color: WoodTheme.goldGlow.withValues(alpha: 0.38),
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
                      Row(
                        children: [
                          const Flexible(
                            child: Text(
                              'Online Hızlı Maç',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Georgia',
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                                color: WoodTheme.parchmentLight,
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
                              color: WoodTheme.brass,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${widget.storage.onlineWins} Galibiyet',
                              style: const TextStyle(
                                fontFamily: 'sans-serif',
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                color: WoodTheme.walnutDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      const Text(
                        '1v1 rastgele rakip • 15→10 sn hızlanan tempo',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'sans-serif',
                          fontSize: 11.5,
                          color: WoodTheme.parchmentDark,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 34,
                  height: 34,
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
                    size: 22,
                    color: WoodTheme.walnutDark,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // 2-Column Illustrated Mode Cards: Arkadaşla Oyna | Antreman Modu
          Row(
            children: [
              Expanded(
                child: _IllustratedModeTile(
                  artwork: const FriendRoomArt(height: 88),
                  title: 'Arkadaşla Oyna',
                  subtitle: 'Davet kodu + Rövanş',
                  badgeText: '1v1 Oda',
                  onTap: () => _openOnlineLobby(OnlineLobbyKind.friend),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _IllustratedModeTile(
                  artwork: const TrainingHourglassArt(height: 88),
                  title: 'Antreman Modu',
                  subtitle: 'Sonsuz kelime zinciri',
                  badgeText: 'Rekor: ${widget.storage.bestFreeChain}',
                  onTap: () => _startTraining(TrainingModeVariant.free),
                ),
              ),
            ],
          ),

          const SizedBox(height: 11),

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
                    vertical: 11,
                  ),
                  child: Row(
                    children: [
                      const DailyWaxSealArt(size: 60),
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
        ],
      ),
    );
  }

  Widget _buildRanksTab() {
    return LeaderboardTab(
      storage: widget.storage,
      dictionary: widget.dictionary,
      cloud: _cloud,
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

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Profile header card + Illustrated Avatar Picker
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: WoodTheme.parchmentLight,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: WoodTheme.walnut, width: 1.8),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    IllustratedAvatar(
                      avatarId: s.avatarId,
                      radius: 26,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.hasUsername ? s.username : 'Misafir',
                            style: const TextStyle(
                              fontFamily: 'Georgia',
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                              color: WoodTheme.inkDark,
                            ),
                          ),
                          Text(
                            '${s.currentRank.name} • ${s.trophies} Kupa',
                            style: const TextStyle(
                              fontFamily: 'sans-serif',
                              fontSize: 12.5,
                              color: WoodTheme.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Adı Düzenle',
                      onPressed: () => _showUsernameDialog(isInitial: false),
                      icon: const Icon(Icons.edit_rounded, color: WoodTheme.walnut),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: AvatarOption.all.map((opt) {
                    final selected = opt.id == s.avatarId;
                    return GestureDetector(
                      onTap: () async {
                        await widget.sound.playTileTap();
                        await s.setAvatarId(opt.id);
                        _cloud.syncProfile();
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.all(2.5),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: selected
                                ? WoodTheme.goldGlow
                                : Colors.transparent,
                            width: 2.2,
                          ),
                        ),
                        child: IllustratedAvatar(
                          avatarId: opt.id,
                          radius: 17,
                          showBrassRing: selected,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Cloud Account & Sync Card (Supabase Auth)
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: WoodTheme.parchmentLight,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: WoodTheme.oakEdge, width: 1.4),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      _cloud.authMode == CloudAuthMode.linkedAccount
                          ? Icons.cloud_done_rounded
                          : Icons.cloud_sync_rounded,
                      color: WoodTheme.walnut,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _cloud.authStatusLabel,
                            style: const TextStyle(
                              fontFamily: 'Georgia',
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: WoodTheme.inkDark,
                            ),
                          ),
                          Text(
                            _cloud.authMode == CloudAuthMode.linkedAccount
                                ? (_cloud.linkedEmail ?? 'İlerlemen bulutta güvende')
                                : 'İlerlemeni kaydet — telefon değiştirsen bile kupaların kaybolmaz.',
                            style: const TextStyle(
                              fontFamily: 'sans-serif',
                              fontSize: 11.5,
                              color: WoodTheme.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Eşitle',
                      onPressed: _cloud.isSyncing ? null : _cloud.syncProfile,
                      icon: _cloud.isSyncing
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: WoodTheme.walnut,
                              ),
                            )
                          : const Icon(
                              Icons.sync_rounded,
                              size: 20,
                              color: WoodTheme.walnut,
                            ),
                    ),
                  ],
                ),
                if (_cloud.authMode != CloudAuthMode.linkedAccount) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: WoodTheme.walnutDark,
                            side: const BorderSide(color: WoodTheme.walnut),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onPressed: () => _linkCloudAccount('google'),
                          icon: const Icon(Icons.g_mobiledata_rounded, size: 22),
                          label: const Text(
                            'Google Bağla',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: WoodTheme.walnutDark,
                            side: const BorderSide(color: WoodTheme.walnut),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onPressed: () => _linkCloudAccount('apple'),
                          icon: const Icon(Icons.apple_rounded, size: 18),
                          label: const Text(
                            'Apple Bağla',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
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
                const Divider(height: 1, color: WoodTheme.parchmentDark),
                ListTile(
                  leading: const Icon(Icons.dns_rounded, color: WoodTheme.walnut),
                  title: const Text(
                    'Online Sunucu Adresi',
                    style: TextStyle(
                      fontFamily: 'sans-serif',
                      fontWeight: FontWeight.w700,
                      color: WoodTheme.inkDark,
                    ),
                  ),
                  subtitle: Text(
                    s.serverUrl,
                    style: const TextStyle(
                      fontFamily: 'sans-serif',
                      fontSize: 12,
                      color: WoodTheme.inkMuted,
                    ),
                  ),
                  trailing: const Icon(Icons.edit_rounded,
                      size: 18, color: WoodTheme.inkMuted),
                  onTap: _showServerUrlDialog,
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
              'Dört Harf: Kelime Zinciri • v1.0.0',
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
  const _HeroWordChainStage();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: WoodTheme.walnutDark,
        image: const DecorationImage(
          image: AssetImage('assets/images/walnut_rack_texture.jpg'),
          fit: BoxFit.cover,
        ),
        border: Border.all(color: WoodTheme.brass, width: 2),
        boxShadow: [
          BoxShadow(
            color: WoodTheme.walnutDark.withValues(alpha: 0.4),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          // Sculpted wooden DÖRT tiles
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: ['D', 'Ö', 'R', 'T']
                .map(
                  (ch) => Container(
                    width: 44,
                    height: 48,
                    margin: const EdgeInsets.symmetric(horizontal: 3.5),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      color: const Color(0xFF916535),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.45),
                          offset: const Offset(0, 3),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(9),
                        image: const DecorationImage(
                          image: AssetImage(
                            'assets/images/oak_tile_texture.jpg',
                          ),
                          fit: BoxFit.cover,
                        ),
                        border: Border.all(
                          color: WoodTheme.brassLight,
                          width: 1.5,
                        ),
                      ),
                      child: Text(
                        ch,
                        style: const TextStyle(
                          fontFamily: 'Georgia',
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          color: WoodTheme.inkDark,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 8),
          const Text(
            'HARF  •  KELİME ZİNCİRİ',
            style: TextStyle(
              fontFamily: 'Georgia',
              fontSize: 13.5,
              fontWeight: FontWeight.w900,
              letterSpacing: 2.3,
              color: WoodTheme.brassLight,
            ),
          ),
        ],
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
          padding: const EdgeInsets.all(10),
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
              const SizedBox(height: 8),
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
              const SizedBox(height: 5),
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
