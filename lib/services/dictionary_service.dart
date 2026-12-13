import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';

import 'turkish_utils.dart';

/// Loads and queries the embedded 4-letter TDK Güncel Türkçe Sözlük dataset.
class DictionaryService {
  DictionaryService._(this._words, this._starters);

  final Map<String, List<String>> _words;
  final List<String> _starters;
  final Random _random = Random();

  static const String assetPath = 'assets/data/tdk_4harf.json';

  /// Loads the bundled TDK 4-letter JSON asset.
  static Future<DictionaryService> loadFromAsset() async {
    final raw = await rootBundle.loadString(assetPath);
    return DictionaryService.fromJsonString(raw);
  }

  /// Parses the dataset from a raw JSON string (handy for unit tests).
  factory DictionaryService.fromJsonString(String rawJson) {
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    final rawWords = decoded['words'] as Map<String, dynamic>;
    final words = <String, List<String>>{};
    rawWords.forEach((key, value) {
      words[TurkishUtils.toUpperTr(key)] =
          (value as List<dynamic>).map((e) => e.toString()).toList(growable: false);
    });
    final starters = (decoded['starters'] as List<dynamic>)
        .map((e) => TurkishUtils.toUpperTr(e.toString()))
        .where(words.containsKey)
        .toList(growable: false);
    return DictionaryService._(words, starters);
  }

  int get totalWordCount => _words.length;
  int get starterCount => _starters.length;

  /// Returns true if [word] exists in the 4-letter TDK dictionary.
  bool isValidWord(String word) {
    return _words.containsKey(TurkishUtils.toUpperTr(word));
  }

  /// Returns TDK definitions for [word].
  List<String> meaningsOf(String word) {
    return _words[TurkishUtils.toUpperTr(word)] ?? const [];
  }

  /// Picks a random high-connectivity starter word.
  String pickRandomStarter() {
    if (_starters.isEmpty) return 'HAVA';
    return _starters[_random.nextInt(_starters.length)];
  }

  /// Deterministically picks today's word so all players start from the same word.
  String pickDailyStarter(DateTime date) {
    if (_starters.isEmpty) return 'HAVA';
    final key = dailyDateKey(date);
    var hash = 2166136261;
    for (final code in key.codeUnits) {
      hash ^= code;
      hash = (hash * 16777619) & 0x7fffffff;
    }
    return _starters[hash % _starters.length];
  }

  static String dailyDateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Returns all valid 1-letter neighbors of [word] that are NOT in [usedWords].
  List<String> unusedOneLetterNeighbors(String word, Set<String> usedWords) {
    final upper = TurkishUtils.toUpperTr(word);
    final letters = TurkishUtils.lettersOf(upper);
    if (letters.length != 4) return const [];

    final results = <String>[];
    for (var pos = 0; pos < 4; pos++) {
      final original = letters[pos];
      for (final ch in TurkishUtils.alphabet) {
        if (ch == original) continue;
        letters[pos] = ch;
        final candidate = letters.join();
        if (_words.containsKey(candidate) && !usedWords.contains(candidate)) {
          results.add(candidate);
        }
      }
      letters[pos] = original;
    }
    return results;
  }

  /// Finds a letter position (0..3) that can be changed to produce at least one
  /// valid, unused 4-letter TDK word. Returns null if no 1-letter move remains.
  int? findHintPosition(String currentWord, Set<String> usedWords) {
    final upper = TurkishUtils.toUpperTr(currentWord);
    final letters = TurkishUtils.lettersOf(upper);
    if (letters.length != 4) return null;

    final validPositions = <int>[];
    for (var pos = 0; pos < 4; pos++) {
      final original = letters[pos];
      var found = false;
      for (final ch in TurkishUtils.alphabet) {
        if (ch == original) continue;
        letters[pos] = ch;
        final candidate = letters.join();
        if (_words.containsKey(candidate) && !usedWords.contains(candidate)) {
          found = true;
          break;
        }
      }
      letters[pos] = original;
      if (found) validPositions.add(pos);
    }

    if (validPositions.isEmpty) return null;
    return validPositions[_random.nextInt(validPositions.length)];
  }
}
