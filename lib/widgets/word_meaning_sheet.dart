import 'package:material_ui/material_ui.dart';

import '../theme/wood_theme.dart';

/// "Bu Ne Demek?" parchment bottom sheet displaying official TDK definitions.
class WordMeaningSheet extends StatelessWidget {
  const WordMeaningSheet({
    super.key,
    required this.word,
    required this.meanings,
  });

  final String word;
  final List<String> meanings;

  static Future<void> show(
    BuildContext context, {
    required String word,
    required List<String> meanings,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => WordMeaningSheet(word: word, meanings: meanings),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [WoodTheme.parchmentLight, WoodTheme.parchment],
            ),
            border: Border.all(color: WoodTheme.brass, width: 2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.4),
                blurRadius: 18,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: WoodTheme.oakEdge.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: WoodTheme.walnut,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: WoodTheme.brassLight),
                    ),
                    child: Text(
                      word,
                      style: const TextStyle(
                        fontFamily: 'Georgia',
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 3,
                        color: WoodTheme.parchmentLight,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Bu Ne Demek?',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: WoodTheme.inkDark,
                          ),
                        ),
                        Text(
                          'TDK Güncel Türkçe Sözlük',
                          style: TextStyle(
                            fontFamily: 'sans-serif',
                            fontSize: 12,
                            color: WoodTheme.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded,
                        color: WoodTheme.inkMuted),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Divider(color: WoodTheme.parchmentDark, height: 1),
              const SizedBox(height: 12),
              if (meanings.isEmpty)
                const Text(
                  'Bu kelime için tanım bulunamadı.',
                  style: TextStyle(
                    fontFamily: 'sans-serif',
                    fontSize: 14,
                    color: WoodTheme.inkMuted,
                  ),
                )
              else
                ...meanings.asMap().entries.map(
                      (entry) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 22,
                              height: 22,
                              margin: const EdgeInsets.only(top: 1, right: 10),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: WoodTheme.oakMid,
                                border: Border.all(color: WoodTheme.oakEdge),
                              ),
                              child: Center(
                                child: Text(
                                  '${entry.key + 1}',
                                  style: const TextStyle(
                                    fontFamily: 'sans-serif',
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: WoodTheme.inkDark,
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                entry.value,
                                style: const TextStyle(
                                  fontFamily: 'sans-serif',
                                  fontSize: 14.5,
                                  height: 1.4,
                                  color: WoodTheme.inkDark,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
