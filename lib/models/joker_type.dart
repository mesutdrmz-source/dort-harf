import 'package:material_ui/material_ui.dart';

/// All 5 jokers in the Dört Harf starting pool.
enum JokerType {
  pass(
    id: 'pass',
    shortLabel: 'PAS',
    title: 'PAS',
    description: 'Kelime aynı kalır, sıra rakibe geçer. Üst üste kullanılamaz.',
    icon: Icons.skip_next_rounded,
    soloCompatible: false,
    akcePrice: 40,
  ),
  extraTime(
    id: 'extra_time',
    shortLabel: '+5s',
    title: '+5 Saniye',
    description: 'Sıkıştığın turda sürene anında 5 saniye ekler.',
    icon: Icons.hourglass_bottom_rounded,
    soloCompatible: true,
    akcePrice: 30,
  ),
  doubleLetter(
    id: 'double_letter',
    shortLabel: '2x',
    title: 'Çift Harf',
    description: 'Bu turda 1 yerine 2 harf birden değiştirebilirsin.',
    icon: Icons.auto_awesome_rounded,
    soloCompatible: true,
    akcePrice: 50,
  ),
  hint(
    id: 'hint',
    shortLabel: 'İpucu',
    title: 'Harf İpucu',
    description: 'Değiştirilebilecek geçerli bir harf kutusunu parlatır.',
    icon: Icons.lightbulb_rounded,
    soloCompatible: true,
    akcePrice: 35,
  ),
  pressure(
    id: 'pressure',
    shortLabel: 'Baskı',
    title: 'Baskı',
    description: 'Rakibin sıradaki tur süresini kısaltır.',
    icon: Icons.bolt_rounded,
    soloCompatible: false,
    akcePrice: 45,
  );

  const JokerType({
    required this.id,
    required this.shortLabel,
    required this.title,
    required this.description,
    required this.icon,
    required this.soloCompatible,
    required this.akcePrice,
  });

  final String id;
  final String shortLabel;
  final String title;
  final String description;
  final IconData icon;
  final bool soloCompatible;
  final int akcePrice;

  static List<JokerType> get soloJokers =>
      values.where((j) => j.soloCompatible).toList(growable: false);
}
