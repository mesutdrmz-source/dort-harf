/// Mode variants supported in Phase 1 training.
enum TrainingModeVariant {
  free('Serbest Antreman', 'Rastgele bol komşulu bir kelimeden başla'),
  daily('Günün Kelimesi', 'Bugün herkes aynı kelimeden başlıyor');

  const TrainingModeVariant(this.title, this.subtitle);

  final String title;
  final String subtitle;
}

/// Summary object passed to the Post-Match / Game Over screen.
class TrainingGameResult {
  const TrainingGameResult({
    required this.variant,
    required this.chain,
    required this.wordsProduced,
    required this.previousBest,
    required this.isNewRecord,
    required this.jokersUsedCount,
    required this.durationSeconds,
  });

  final TrainingModeVariant variant;
  final List<String> chain;
  final int wordsProduced;
  final int previousBest;
  final bool isNewRecord;
  final int jokersUsedCount;
  final int durationSeconds;
}
