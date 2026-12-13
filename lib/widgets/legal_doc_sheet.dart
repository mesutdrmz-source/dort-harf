import 'package:material_ui/material_ui.dart';

import '../data/legal_texts.dart';
import '../theme/wood_theme.dart';

/// Warm parchment modal bottom sheet for displaying Privacy Policy & Terms of Service.
class LegalDocSheet extends StatelessWidget {
  const LegalDocSheet({
    super.key,
    required this.title,
    required this.icon,
    required this.sections,
  });

  final String title;
  final IconData icon;
  final List<LegalSection> sections;

  static Future<void> showPrivacyPolicy(BuildContext context) {
    return _show(
      context,
      title: 'Gizlilik Politikası',
      icon: Icons.privacy_tip_rounded,
      sections: LegalTexts.privacyPolicy,
    );
  }

  static Future<void> showTermsOfService(BuildContext context) {
    return _show(
      context,
      title: 'Kullanım Koşulları',
      icon: Icons.description_rounded,
      sections: LegalTexts.termsOfService,
    );
  }

  static Future<void> _show(
    BuildContext context, {
    required String title,
    required IconData icon,
    required List<LegalSection> sections,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => LegalDocSheet(
        title: title,
        icon: icon,
        sections: sections,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.of(context).size.height * 0.82;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: const BoxDecoration(
        color: WoodTheme.parchmentLight,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(color: WoodTheme.brass, width: 2.2),
          left: BorderSide(color: WoodTheme.brass, width: 1.5),
          right: BorderSide(color: WoodTheme.brass, width: 1.5),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Container(
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: WoodTheme.oakEdge,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 12, 10),
            child: Row(
              children: [
                Icon(icon, color: WoodTheme.walnut, size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontFamily: 'Georgia',
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: WoodTheme.inkDark,
                        ),
                      ),
                      const Text(
                        'Son güncelleme: ${LegalTexts.lastUpdated}',
                        style: TextStyle(
                          fontFamily: 'sans-serif',
                          fontSize: 11,
                          color: WoodTheme.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Kapat',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded, color: WoodTheme.walnut),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: WoodTheme.parchmentDark),
          Flexible(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
              itemCount: sections.length,
              separatorBuilder: (_, _) => const SizedBox(height: 14),
              itemBuilder: (context, index) {
                final sec = sections[index];
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sec.heading,
                      style: const TextStyle(
                        fontFamily: 'Georgia',
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: WoodTheme.walnutDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      sec.body,
                      style: const TextStyle(
                        fontFamily: 'sans-serif',
                        fontSize: 12.8,
                        height: 1.48,
                        color: WoodTheme.inkDark,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
