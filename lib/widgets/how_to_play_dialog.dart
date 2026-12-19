import 'package:material_ui/material_ui.dart';

import '../models/joker_type.dart';
import '../services/sound_service.dart';
import '../services/turkish_utils.dart';
import '../theme/wood_theme.dart';

/// Interactive 3-step Warm & Classic Wood tutorial dialog ("Nasıl Oynanır?").
class HowToPlayDialog extends StatefulWidget {
  const HowToPlayDialog({super.key, this.sound});

  final SoundService? sound;

  static Future<void> show(BuildContext context, {SoundService? sound}) {
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => HowToPlayDialog(sound: sound),
    );
  }

  @override
  State<HowToPlayDialog> createState() => _HowToPlayDialogState();
}

class _HowToPlayDialogState extends State<HowToPlayDialog> {
  int _step = 0;

  // Step 0 interactive mini-demo state
  bool _demoTileSelected = false;
  bool _demoCompleted = false;
  String _demoWord = 'HAVA';
  String? _demoHint;
  bool _demoHintIsError = false;

  void _resetDemo() {
    widget.sound?.playTileTap();
    setState(() {
      _demoTileSelected = false;
      _demoCompleted = false;
      _demoWord = 'HAVA';
      _demoHint = null;
      _demoHintIsError = false;
    });
  }

  void _onDemoTileTap(int index) {
    if (_demoCompleted) return;
    if (index == 2) {
      widget.sound?.playTileTap();
      setState(() {
        _demoTileSelected = true;
        _demoHint = null;
        _demoHintIsError = false;
      });
    } else {
      widget.sound?.playTileTap();
      setState(() {
        _demoHint = 'Bu denemede "V" (3. harf) taşına dokun!';
        _demoHintIsError = false;
      });
    }
  }

  void _onDemoKeyTap(String keyLetter) {
    if (_demoCompleted) return;
    if (!_demoTileSelected) {
      widget.sound?.playTileTap();
      setState(() {
        _demoHint = 'Önce yukarıdaki "V" harf taşına dokun!';
        _demoHintIsError = false;
      });
      return;
    }

    if (keyLetter == 'L') {
      widget.sound?.playWordAccepted();
      setState(() {
        _demoWord = 'HALA';
        _demoCompleted = true;
        _demoHint = null;
        _demoHintIsError = false;
      });
    } else if (keyLetter == 'T') {
      widget.sound?.playWordAccepted();
      setState(() {
        _demoWord = 'HATA';
        _demoCompleted = true;
        _demoHint = null;
        _demoHintIsError = false;
      });
    } else {
      widget.sound?.playError();
      setState(() {
        _demoHint = '"HASA" sözlükte yok — "L" harfine dokun!';
        _demoHintIsError = true;
      });
    }
  }

  void _goToStep(int next) {
    widget.sound?.playTileTap();
    setState(() => _step = next.clamp(0, 2));
  }

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.of(context).size.height;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 370,
          maxHeight: screenH * 0.86,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: WoodTheme.parchmentLight,
            image: const DecorationImage(
              image: AssetImage('assets/images/parchment_paper_bg.jpg'),
              fit: BoxFit.cover,
              opacity: 0.35,
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: WoodTheme.brass, width: 2.4),
            boxShadow: [
              BoxShadow(
                color: WoodTheme.walnutDark.withValues(alpha: 0.55),
                blurRadius: 22,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header Row: Badge + Step label + Close
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        gradient: const LinearGradient(
                          colors: [WoodTheme.goldGlow, WoodTheme.brass],
                        ),
                        border: Border.all(
                          color: WoodTheme.walnutDark,
                          width: 1.1,
                        ),
                      ),
                      child: const Text(
                        'NASIL OYNANIR?',
                        style: TextStyle(
                          fontFamily: 'Georgia',
                          fontSize: 11.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.9,
                          color: WoodTheme.walnutDark,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Adım ${_step + 1} / 3',
                        style: const TextStyle(
                          fontFamily: 'sans-serif',
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: WoodTheme.inkMuted,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Kapat',
                      visualDensity: VisualDensity.compact,
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: WoodTheme.walnut,
                        size: 22,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 6),

                // 3-step progress indicator
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(3, (i) {
                    final active = i == _step;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: active ? 28 : 9,
                      height: 7,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(6),
                        color: active
                            ? WoodTheme.brass
                            : WoodTheme.oakEdge.withValues(alpha: 0.45),
                      ),
                    );
                  }),
                ),

                const SizedBox(height: 12),

                // Scrollable Step Content
                Flexible(
                  child: SingleChildScrollView(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 180),
                      child: _buildStepBody(),
                    ),
                  ),
                ),

                const SizedBox(height: 14),
                const Divider(height: 1, color: WoodTheme.parchmentDark),
                const SizedBox(height: 10),

                // Footer Navigation Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton(
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: () {
                        if (_step > 0) {
                          _goToStep(_step - 1);
                        } else {
                          Navigator.of(context).pop();
                        }
                      },
                      child: Text(
                        _step > 0 ? 'Geri' : 'Atla',
                        style: const TextStyle(
                          fontFamily: 'sans-serif',
                          fontWeight: FontWeight.w700,
                          color: WoodTheme.inkMuted,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: _step < 2
                          ? ElevatedButton(
                              key: const ValueKey('tutorial_next_btn'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: WoodTheme.walnutDark,
                                foregroundColor: WoodTheme.parchmentLight,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 11,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  side: const BorderSide(
                                    color: WoodTheme.brassLight,
                                    width: 1.2,
                                  ),
                                ),
                              ),
                              onPressed: () => _goToStep(_step + 1),
                              child: const FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  'İleri →',
                                  maxLines: 1,
                                  style: TextStyle(
                                    fontFamily: 'Georgia',
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            )
                          : ElevatedButton(
                              key: const ValueKey('tutorial_finish_btn'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF1F543A),
                                foregroundColor: WoodTheme.goldGlow,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 11,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  side: const BorderSide(
                                    color: WoodTheme.goldGlow,
                                    width: 1.4,
                                  ),
                                ),
                              ),
                              onPressed: () {
                                widget.sound?.playTileTap();
                                Navigator.of(context).pop();
                              },
                              child: const FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  'Anladım, Oyna!',
                                  maxLines: 1,
                                  style: TextStyle(
                                    fontFamily: 'Georgia',
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStepBody() {
    switch (_step) {
      case 0:
        return _buildInteractiveDemoStep();
      case 1:
        return _buildChainRulesStep();
      default:
        return _buildJokersStep();
    }
  }

  Widget _buildInteractiveDemoStep() {
    final letters = TurkishUtils.lettersOf(_demoWord);
    final instructionText = _demoCompleted
        ? 'Harika! HAVA → $_demoWord geçerli TDK kelimesi! (+4 sn)'
        : _demoHint ??
            (_demoTileSelected
                ? '2. Harika! Şimdi aşağıdaki klavyeden "L" harfine dokun!'
                : '1. Değiştirmek istediğin harfe dokun — önce "V" taşına tıkla!');

    return Column(
      key: const ValueKey('tutorial_step_0'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          '1. Tek Harf Değiştir! (Hemen Dene)',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Georgia',
            fontSize: 16.5,
            fontWeight: FontWeight.w900,
            color: WoodTheme.inkDark,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Her hamlede 4 harfli kelimenin sadece 1 harfini değiştirerek yeni bir Türkçe kelime türet.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'sans-serif',
            fontSize: 12.2,
            height: 1.35,
            color: WoodTheme.inkMuted,
          ),
        ),
        const SizedBox(height: 14),

        // Walnut Tile Rack Demo
        Container(
          padding: const EdgeInsets.fromLTRB(10, 14, 10, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: WoodTheme.walnutDark,
            image: const DecorationImage(
              image: AssetImage('assets/images/walnut_rack_texture.jpg'),
              fit: BoxFit.cover,
            ),
            border: Border.all(
              color: _demoCompleted ? WoodTheme.forestSuccess : WoodTheme.brass,
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: WoodTheme.walnutDark.withValues(alpha: 0.35),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: List.generate(4, (i) {
              final isTarget = i == 2;
              final showTapBadge =
                  isTarget && !_demoTileSelected && !_demoCompleted;
              final isSelected = isTarget && _demoTileSelected && !_demoCompleted;
              final isSuccess = isTarget && _demoCompleted;

              final borderColor = isSuccess
                  ? WoodTheme.forestSuccess
                  : (isSelected || showTapBadge)
                      ? WoodTheme.goldGlow
                      : WoodTheme.oakEdge;

              return Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.topCenter,
                children: [
                  GestureDetector(
                    key: ValueKey('tutorial_tile_$i'),
                    onTap: () => _onDemoTileTap(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      width: 54,
                      height: 58,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(11),
                        color: const Color(0xFF916535),
                        boxShadow: [
                          if (isSelected || showTapBadge)
                            BoxShadow(
                              color: WoodTheme.goldGlow.withValues(alpha: 0.65),
                              blurRadius: 10,
                              spreadRadius: 1,
                            )
                          else if (isSuccess)
                            BoxShadow(
                              color: WoodTheme.forestSuccess
                                  .withValues(alpha: 0.55),
                              blurRadius: 10,
                              spreadRadius: 1,
                            ),
                        ],
                      ),
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          image: const DecorationImage(
                            image: AssetImage(
                              'assets/images/oak_tile_texture.jpg',
                            ),
                            fit: BoxFit.cover,
                          ),
                          border: Border.all(
                            color: borderColor,
                            width: (isSelected || showTapBadge || isSuccess)
                                ? 2.6
                                : 1.4,
                          ),
                        ),
                        child: Text(
                          letters[i],
                          style: TextStyle(
                            fontFamily: 'Georgia',
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                            color: isSuccess
                                ? WoodTheme.forestSuccess
                                : WoodTheme.inkDark,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (showTapBadge)
                    Positioned(
                      top: -11,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: WoodTheme.goldGlow,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: WoodTheme.walnutDark,
                            width: 1,
                          ),
                        ),
                        child: const Text(
                          'Dokun!',
                          style: TextStyle(
                            fontFamily: 'sans-serif',
                            fontSize: 9.5,
                            fontWeight: FontWeight.w900,
                            color: WoodTheme.walnutDark,
                          ),
                        ),
                      ),
                    ),
                ],
              );
            }),
          ),
        ),

        const SizedBox(height: 12),

        // Dynamic Instruction / Success Banner
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: _demoCompleted
                ? WoodTheme.forestSoft
                : _demoHintIsError
                    ? WoodTheme.crimsonSoft
                    : WoodTheme.parchmentDark.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _demoCompleted
                  ? WoodTheme.forestSuccess
                  : _demoHintIsError
                      ? WoodTheme.crimsonError
                      : WoodTheme.brassDark,
              width: 1.3,
            ),
          ),
          child: Text(
            instructionText,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'sans-serif',
              fontSize: 12.2,
              fontWeight: FontWeight.w800,
              color: _demoCompleted
                  ? WoodTheme.forestSuccess
                  : _demoHintIsError
                      ? WoodTheme.crimsonError
                      : WoodTheme.inkDark,
            ),
          ),
        ),

        const SizedBox(height: 12),

        // Mini Tactile Oak Keyboard Row
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            color: WoodTheme.walnutDark.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: WoodTheme.brassDark, width: 1.4),
          ),
          child: Column(
            children: [
              const Text(
                'ÖRNEK KLAVYE',
                style: TextStyle(
                  fontFamily: 'sans-serif',
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                  color: WoodTheme.parchmentDark,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: ['L', 'T', 'S'].map((letter) {
                  final highlight =
                      letter == 'L' && _demoTileSelected && !_demoCompleted;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        key: ValueKey('tutorial_key_$letter'),
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => _onDemoKeyTap(letter),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 140),
                          width: 58,
                          height: 46,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: highlight
                                  ? const [WoodTheme.goldGlow, WoodTheme.brass]
                                  : const [
                                      WoodTheme.oakLight,
                                      WoodTheme.oakMid,
                                    ],
                            ),
                            border: Border.all(
                              color: highlight
                                  ? WoodTheme.parchmentLight
                                  : WoodTheme.oakEdge,
                              width: highlight ? 2.2 : 1.2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.3),
                                offset: const Offset(0, 2.5),
                                blurRadius: 2,
                              ),
                            ],
                          ),
                          child: Text(
                            letter,
                            style: const TextStyle(
                              fontFamily: 'Georgia',
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: WoodTheme.inkDark,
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
        ),

        if (_demoCompleted) ...[
          const SizedBox(height: 6),
          Center(
            child: TextButton.icon(
              onPressed: _resetDemo,
              icon: const Icon(
                Icons.replay_rounded,
                size: 16,
                color: WoodTheme.walnut,
              ),
              label: const Text(
                'Tekrar Dene',
                style: TextStyle(
                  fontFamily: 'sans-serif',
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: WoodTheme.walnut,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildChainRulesStep() {
    const chain = ['HAVA', 'HALA', 'HATA', 'KATA'];

    return Column(
      key: const ValueKey('tutorial_step_1'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          '2. Kelime Zincirini Uzat!',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Georgia',
            fontSize: 16.5,
            fontWeight: FontWeight.w900,
            color: WoodTheme.inkDark,
          ),
        ),
        const SizedBox(height: 12),

        // Visual Stitched Word Chain Preview
        Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          decoration: BoxDecoration(
            color: WoodTheme.parchmentDark.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: WoodTheme.brassDark, width: 1.2),
          ),
          child: Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 4,
            runSpacing: 6,
            children: [
              for (var i = 0; i < chain.length; i++) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(9),
                    image: const DecorationImage(
                      image: AssetImage('assets/images/oak_tile_texture.jpg'),
                      fit: BoxFit.cover,
                    ),
                    border: Border.all(
                      color: i == 0 ? WoodTheme.walnutDark : WoodTheme.oakEdge,
                      width: 1.4,
                    ),
                  ),
                  child: Text(
                    chain[i],
                    style: const TextStyle(
                      fontFamily: 'Georgia',
                      fontSize: 13.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.1,
                      color: WoodTheme.inkDark,
                    ),
                  ),
                ),
                if (i < chain.length - 1)
                  const Icon(
                    Icons.arrow_forward_rounded,
                    size: 16,
                    color: WoodTheme.brassDark,
                  ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 14),

        const _TutorialRuleTile(
          icon: Icons.timer_rounded,
          title: 'Süre & Tempo',
          body:
              'Antreman\'da her kelime süre ekler; Online 1v1\'de tur süresi 15 → 10 sn hızlanır.',
        ),
        const SizedBox(height: 8),
        const _TutorialRuleTile(
          icon: Icons.menu_book_rounded,
          title: 'TDK Sözlük & Tekrar Yok',
          body:
              'Sadece geçerli 4 harfli TDK kelimeleri kabul edilir; aynı kelime maçta tekrar kullanılamaz.',
        ),
        const SizedBox(height: 8),
        const _TutorialRuleTile(
          icon: Icons.lightbulb_outline_rounded,
          title: 'Bu Ne Demek?',
          body:
              'Maç sonunda zincirdeki herhangi bir kelimeye dokunup resmi TDK anlamını okuyabilirsin.',
        ),
      ],
    );
  }

  Widget _buildJokersStep() {
    return Column(
      key: const ValueKey('tutorial_step_2'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          '3. 5 Stratejik Joker',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Georgia',
            fontSize: 16.5,
            fontWeight: FontWeight.w900,
            color: WoodTheme.inkDark,
          ),
        ),
        const SizedBox(height: 10),
        ...JokerType.values.map(
          (joker) => Container(
            margin: const EdgeInsets.only(bottom: 7),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.62),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: WoodTheme.oakEdge.withValues(alpha: 0.7),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: WoodTheme.walnutDark,
                    border: Border.all(color: WoodTheme.goldGlow, width: 1.3),
                  ),
                  child: Icon(
                    joker.icon,
                    size: 18,
                    color: WoodTheme.goldGlow,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        joker.title,
                        style: const TextStyle(
                          fontFamily: 'Georgia',
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: WoodTheme.inkDark,
                        ),
                      ),
                      Text(
                        joker.description,
                        style: const TextStyle(
                          fontFamily: 'sans-serif',
                          fontSize: 11.2,
                          height: 1.25,
                          color: WoodTheme.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: WoodTheme.walnutDark,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: WoodTheme.brass, width: 1.4),
          ),
          child: const Text(
            'Adil Oyun: Maç öncesi en fazla 3 joker seçilir ve her joker maçta en fazla 1 kez kullanılır.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'sans-serif',
              fontSize: 11.4,
              fontWeight: FontWeight.w700,
              height: 1.35,
              color: WoodTheme.goldGlow,
            ),
          ),
        ),
      ],
    );
  }
}

class _TutorialRuleTile extends StatelessWidget {
  const _TutorialRuleTile({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.62),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: WoodTheme.oakEdge.withValues(alpha: 0.7)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: WoodTheme.walnut,
              border: Border.all(color: WoodTheme.brassLight, width: 1.2),
            ),
            child: Icon(icon, size: 17, color: WoodTheme.goldGlow),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Georgia',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: WoodTheme.inkDark,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  body,
                  style: const TextStyle(
                    fontFamily: 'sans-serif',
                    fontSize: 11.6,
                    height: 1.32,
                    color: WoodTheme.inkMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
