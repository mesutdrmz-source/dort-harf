import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/cloud_models.dart';
import '../services/monetization_service.dart';
import '../theme/wood_theme.dart';

/// Warm-wood modal experience for watching an AdMob Rewarded Ad (mobile)
/// or running the 2-second SSV server verification preview on Web/dev.
class RewardedAdDialog extends StatefulWidget {
  const RewardedAdDialog({
    super.key,
    required this.monetization,
  });

  final MonetizationService monetization;

  static Future<RewardGrantResult?> show(
    BuildContext context, {
    required MonetizationService monetization,
  }) {
    return showDialog<RewardGrantResult>(
      context: context,
      barrierDismissible: false,
      builder: (_) => RewardedAdDialog(monetization: monetization),
    );
  }

  @override
  State<RewardedAdDialog> createState() => _RewardedAdDialogState();
}

class _RewardedAdDialogState extends State<RewardedAdDialog> {
  int _countdown = 2;
  bool _claiming = false;
  RewardGrantResult? _result;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.monetization.isAdMobLive) {
      _runLiveAd();
    } else {
      _startSimulatedCountdown();
    }
  }

  Future<void> _runLiveAd() async {
    setState(() => _claiming = true);
    final res = await widget.monetization.watchRewardedAdForRandomJoker();
    if (mounted) {
      setState(() {
        _claiming = false;
        _result = res;
      });
    }
  }

  void _startSimulatedCountdown() {
    _timer = Timer.periodic(const Duration(seconds: 1), (t) async {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_countdown > 1) {
        setState(() => _countdown--);
      } else {
        t.cancel();
        setState(() {
          _countdown = 0;
          _claiming = true;
        });
        final res = await widget.monetization.watchRewardedAdForRandomJoker();
        if (mounted) {
          setState(() {
            _claiming = false;
            _result = res;
          });
        }
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    final grantedJoker =
        result != null && result.grantedJokers.isNotEmpty
            ? result.grantedJokers.keys.first
            : null;

    return AlertDialog(
      backgroundColor: WoodTheme.parchmentLight,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: WoodTheme.walnut, width: 2),
      ),
      contentPadding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (result == null) ...[
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: WoodTheme.walnut,
                border: Border.all(color: WoodTheme.brassLight, width: 2),
              ),
              child: Icon(
                _claiming
                    ? Icons.verified_rounded
                    : Icons.ondemand_video_rounded,
                size: 30,
                color: WoodTheme.goldGlow,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              _claiming
                  ? 'Ödül Sunucuda Doğrulanıyor...'
                  : 'Ödüllü Reklam İzleniyor ($_countdown sn)',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Georgia',
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: WoodTheme.inkDark,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'AdMob SSV doğrulaması tamamlanınca 5 jokerden rastgele +1 adet çantana eklenecek.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'sans-serif',
                fontSize: 12.5,
                color: WoodTheme.inkMuted,
              ),
            ),
            const SizedBox(height: 16),
            const LinearProgressIndicator(
              color: WoodTheme.walnut,
              backgroundColor: WoodTheme.parchmentDark,
            ),
          ] else ...[
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: result.success
                    ? WoodTheme.forestSuccess
                    : WoodTheme.crimsonError,
                border: Border.all(color: WoodTheme.brassLight, width: 2.2),
              ),
              child: Icon(
                grantedJoker?.icon ??
                    (result.success
                        ? Icons.card_giftcard_rounded
                        : Icons.error_outline_rounded),
                size: 34,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              result.success ? 'Tebrikler!' : 'Ödül Alınamadı',
              style: const TextStyle(
                fontFamily: 'Georgia',
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: WoodTheme.inkDark,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              result.message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'sans-serif',
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: WoodTheme.inkDark,
              ),
            ),
            if (result.isSimulated) ...[
              const SizedBox(height: 6),
              const Text(
                'Web / Geliştirme Önizleme Modu (Android & iOS derlemede gerçek AdMob reklamı açılır)',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'sans-serif',
                  fontSize: 11,
                  color: WoodTheme.inkMuted,
                ),
              ),
            ],
            const SizedBox(height: 18),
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
                onPressed: () => Navigator.of(context).pop(result),
                child: const Text(
                  'Harika!',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
