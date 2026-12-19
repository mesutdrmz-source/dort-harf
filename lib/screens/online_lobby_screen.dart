import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/joker_type.dart';
import '../services/dictionary_service.dart';
import '../services/monetization_service.dart';
import '../services/online_match_service.dart';
import '../services/sound_service.dart';
import '../services/storage_service.dart';
import '../theme/wood_theme.dart';
import '../widgets/joker_loadout_selector.dart';
import '../widgets/parchment_scaffold.dart';
import 'online_game_screen.dart';

enum OnlineLobbyKind { quick, friend }

/// Lobby for Online Quick Match (with 7s smart bot) & Play with a Friend (code + WhatsApp).
class OnlineLobbyScreen extends StatefulWidget {
  const OnlineLobbyScreen({
    super.key,
    required this.kind,
    required this.dictionary,
    required this.storage,
    required this.sound,
    this.monetization,
  });

  final OnlineLobbyKind kind;
  final DictionaryService dictionary;
  final StorageService storage;
  final SoundService sound;
  final MonetizationService? monetization;

  @override
  State<OnlineLobbyScreen> createState() => _OnlineLobbyScreenState();
}

class _OnlineLobbyScreenState extends State<OnlineLobbyScreen> {
  late final OnlineMatchService _service;
  late List<JokerType> _selectedLoadout;
  final TextEditingController _codeController = TextEditingController();

  Timer? _waitCounterTimer;
  int _waitingSeconds = 0;
  bool _navigatedToMatch = false;

  @override
  void initState() {
    super.initState();
    _service = OnlineMatchService(
      storage: widget.storage,
      sound: widget.sound,
    );
    // Filter out any 0-stock jokers from saved loadout
    _selectedLoadout = widget.storage.selectedLoadout
        .where((j) => widget.storage.jokerCount(j) > 0)
        .toList();
    _service.addListener(_onServiceUpdate);
  }

  void _onServiceUpdate() {
    if (!mounted) return;

    if (_service.phase == OnlineConnectionPhase.queueWaiting &&
        _waitCounterTimer == null) {
      _waitingSeconds = 0;
      _waitCounterTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _waitingSeconds++);
      });
    } else if (_service.phase != OnlineConnectionPhase.queueWaiting) {
      _waitCounterTimer?.cancel();
      _waitCounterTimer = null;
    }

    if (_service.phase == OnlineConnectionPhase.inMatch &&
        _service.matchState != null &&
        !_navigatedToMatch) {
      _navigatedToMatch = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => OnlineGameScreen(
              service: _service,
              dictionary: widget.dictionary,
              storage: widget.storage,
              sound: widget.sound,
              monetization: widget.monetization,
            ),
          ),
        );
      });
    }

    setState(() {});
  }

  @override
  void dispose() {
    _waitCounterTimer?.cancel();
    _service.removeListener(_onServiceUpdate);
    // Only dispose the service if we did NOT hand it off to OnlineGameScreen!
    if (!_navigatedToMatch) {
      _service.dispose();
    }
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _copyCode(String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    await widget.sound.playTileTap();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: WoodTheme.walnut,
        behavior: SnackBarBehavior.floating,
        content: Text(
          'Davet kodu kopyalandı: $code',
          style: const TextStyle(color: WoodTheme.parchmentLight),
        ),
      ),
    );
  }

  Future<void> _shareOnWhatsApp(String code) async {
    await widget.sound.playTileTap();
    final msg = Uri.encodeComponent(
      'Dört Harf: Kelime Zinciri maçına gel! 🪵🔤\n'
      'Arkadaş Odası Davet Kodun: $code\n'
      'Kodu gir, 4 harfli kelimelerde kapışalım!',
    );
    final uri = Uri.parse('https://wa.me/?text=$msg');
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      await _copyCode(code);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isQuick = widget.kind == OnlineLobbyKind.quick;
    final phase = _service.phase;

    return ParchmentScaffold(
      body: Column(
        children: [
          // Top Header
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
            child: Row(
              children: [
                InkWell(
                  onTap: () {
                    _service.leaveQueue();
                    _service.leaveFriendRoom();
                    Navigator.of(context).pop();
                  },
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: WoodTheme.parchmentDark,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: WoodTheme.oakEdge),
                    ),
                    child: const Icon(
                      Icons.arrow_back_rounded,
                      size: 20,
                      color: WoodTheme.inkDark,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isQuick ? 'Online Hızlı Maç' : 'Arkadaşla Oyna',
                        style: const TextStyle(
                          fontFamily: 'Georgia',
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                          color: WoodTheme.inkDark,
                        ),
                      ),
                      Text(
                        isQuick
                            ? '15→10 sn tempo • Kupa & Rütbe maçı'
                            : 'Davet kodu ile 1v1 • Jokerler açık, kupa etkisiz',
                        style: const TextStyle(
                          fontFamily: 'sans-serif',
                          fontSize: 11.5,
                          color: WoodTheme.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          if (_service.bannerText != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: _service.bannerIsError
                      ? WoodTheme.crimsonSoft
                      : WoodTheme.parchmentDark,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _service.bannerIsError
                        ? WoodTheme.crimsonError
                        : WoodTheme.brass,
                  ),
                ),
                child: Text(
                  _service.bannerText!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'sans-serif',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: _service.bannerIsError
                        ? WoodTheme.crimsonError
                        : WoodTheme.inkDark,
                  ),
                ),
              ),
            ),

          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
              child: Column(
                children: [
                  // Pre-match 3-joker loadout selector (shown before entering queue/room)
                  if (phase != OnlineConnectionPhase.queueWaiting &&
                      phase != OnlineConnectionPhase.friendWaiting) ...[
                    JokerLoadoutSelector(
                      storage: widget.storage,
                      selected: _selectedLoadout,
                      onChanged: (next) {
                        widget.sound.playTileTap();
                        setState(() => _selectedLoadout = next);
                      },
                    ),
                    const SizedBox(height: 16),
                  ],

                  if (phase == OnlineConnectionPhase.error &&
                      _service.connectionError != null) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: WoodTheme.crimsonSoft,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: WoodTheme.crimsonError),
                      ),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.cloud_off_rounded,
                            color: WoodTheme.crimsonError,
                            size: 28,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _service.connectionError!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: 'sans-serif',
                              fontSize: 12.5,
                              color: WoodTheme.crimsonError,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  if (isQuick) _buildQuickMatchArea(phase) else _buildFriendArea(phase),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickMatchArea(OnlineConnectionPhase phase) {
    if (phase == OnlineConnectionPhase.connecting ||
        phase == OnlineConnectionPhase.queueWaiting) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
        decoration: BoxDecoration(
          color: WoodTheme.parchmentLight,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: WoodTheme.brass, width: 2),
        ),
        child: Column(
          children: [
            const SizedBox(
              width: 54,
              height: 54,
              child: CircularProgressIndicator(
                strokeWidth: 4.5,
                color: WoodTheme.walnut,
                backgroundColor: WoodTheme.parchmentDark,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              phase == OnlineConnectionPhase.connecting
                  ? 'Oyun sunucusuna bağlanılıyor...'
                  : 'Rakip Aranıyor... ($_waitingSeconds sn)',
              style: const TextStyle(
                fontFamily: 'Georgia',
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: WoodTheme.inkDark,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Sana denk bir rakip aranıyor, eşleşme yapılınca maç hemen başlayacak.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'sans-serif',
                fontSize: 12.5,
                color: WoodTheme.inkMuted,
              ),
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: WoodTheme.walnut,
                side: const BorderSide(color: WoodTheme.walnut, width: 1.8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: _service.leaveQueue,
              icon: const Icon(Icons.close_rounded, size: 18),
              label: const Text('Aramayı İptal Et'),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: WoodTheme.parchmentLight,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: WoodTheme.oakEdge),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hızlı Maç Kuralları',
                style: TextStyle(
                  fontFamily: 'Georgia',
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: WoodTheme.inkDark,
                ),
              ),
              SizedBox(height: 6),
              Text(
                '• Turlar 15 saniyeden başlar, ilerledikçe 10 saniyeye hızlanır.\n'
                '• Galibiyet +20 Kupa kazandırır; Söz & Ustalık rütben yükselir.\n'
                '• Kullanılan kelime tekrar yazılamaz; üst üste PAS kullanılamaz.',
                style: TextStyle(
                  fontFamily: 'sans-serif',
                  fontSize: 12.5,
                  height: 1.45,
                  color: WoodTheme.inkMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: WoodTheme.walnut,
              foregroundColor: WoodTheme.parchmentLight,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: WoodTheme.brassLight, width: 2),
              ),
            ),
            onPressed: () => _service.joinQuickMatch(_selectedLoadout),
            icon: const Icon(Icons.flash_on_rounded, color: WoodTheme.goldGlow),
            label: const Text(
              'Rakip Bul (Maça Başla)',
              style: TextStyle(
                fontFamily: 'Georgia',
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFriendArea(OnlineConnectionPhase phase) {
    if (phase == OnlineConnectionPhase.friendWaiting &&
        _service.friendRoomCode != null) {
      final code = _service.friendRoomCode!;
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: WoodTheme.parchmentLight,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: WoodTheme.brass, width: 2),
        ),
        child: Column(
          children: [
            const Text(
              'ARKADAŞ ODASI HAZIR',
              style: TextStyle(
                fontFamily: 'sans-serif',
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
                color: WoodTheme.inkMuted,
              ),
            ),
            const SizedBox(height: 12),
            // Big carved wooden code tiles
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: code
                  .split('')
                  .map(
                    (digit) => Container(
                      width: 52,
                      height: 60,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [WoodTheme.oakLight, WoodTheme.oakDark],
                        ),
                        border: Border.all(color: WoodTheme.walnut, width: 2),
                      ),
                      child: Center(
                        child: Text(
                          digit,
                          style: const TextStyle(
                            fontFamily: 'Georgia',
                            fontSize: 30,
                            fontWeight: FontWeight.w900,
                            color: WoodTheme.inkDark,
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 14),
            const Text(
              'Bu kodu arkadaşına gönder. Katıldığı an maç başlayacak!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'sans-serif',
                fontSize: 12.5,
                color: WoodTheme.inkMuted,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF25854A),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () => _shareOnWhatsApp(code),
                icon: const Icon(Icons.share_rounded),
                label: const Text(
                  'WhatsApp\'tan Davet Et',
                  style: TextStyle(
                    fontFamily: 'sans-serif',
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: WoodTheme.walnut,
                      side: const BorderSide(color: WoodTheme.walnut, width: 1.6),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () => _copyCode(code),
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    label: const Text('Kodu Kopyala'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: WoodTheme.crimsonError,
                      side: const BorderSide(
                        color: WoodTheme.crimsonError,
                        width: 1.4,
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _service.leaveFriendRoom,
                    icon: const Icon(Icons.close_rounded, size: 18),
                    label: const Text('Odayı Kapat'),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        // Card 1: Create Friend Room
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: WoodTheme.parchmentLight,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: WoodTheme.walnut, width: 1.8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Yeni Oda Kur',
                style: TextStyle(
                  fontFamily: 'Georgia',
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                  color: WoodTheme.inkDark,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                '4 haneli davet kodu üretip WhatsApp\'tan arkadaşını çağır.',
                style: TextStyle(
                  fontFamily: 'sans-serif',
                  fontSize: 12.5,
                  color: WoodTheme.inkMuted,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: WoodTheme.walnut,
                    foregroundColor: WoodTheme.parchmentLight,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: const BorderSide(color: WoodTheme.brassLight),
                    ),
                  ),
                  onPressed: phase == OnlineConnectionPhase.connecting
                      ? null
                      : () => _service.createFriendRoom(_selectedLoadout),
                  icon: const Icon(Icons.add_circle_outline_rounded),
                  label: const Text(
                    'Oda Kur & Kod Al',
                    style: TextStyle(
                      fontFamily: 'sans-serif',
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // Card 2: Join Friend Room
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: WoodTheme.parchmentLight,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: WoodTheme.oakEdge, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Davet Koduyla Katıl',
                style: TextStyle(
                  fontFamily: 'Georgia',
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                  color: WoodTheme.inkDark,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _codeController,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'Georgia',
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 4,
                        color: WoodTheme.inkDark,
                      ),
                      decoration: InputDecoration(
                        counterText: '',
                        hintText: '4829',
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.7),
                        contentPadding: const EdgeInsets.symmetric(vertical: 12),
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
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: WoodTheme.brass,
                      foregroundColor: WoodTheme.walnutDark,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 16,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: const BorderSide(color: WoodTheme.walnutDark),
                      ),
                    ),
                    onPressed: phase == OnlineConnectionPhase.connecting
                        ? null
                        : () => _service.joinFriendRoom(
                              _codeController.text,
                              _selectedLoadout,
                            ),
                    child: const Text(
                      'Katıl',
                      style: TextStyle(
                        fontFamily: 'sans-serif',
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
