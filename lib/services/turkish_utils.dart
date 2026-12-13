/// Turkish alphabet and locale-safe string helpers for Dört Harf.
class TurkishUtils {
  static const List<String> alphabet = [
    'A', 'B', 'C', 'Ç', 'D', 'E', 'F', 'G', 'Ğ', 'H',
    'I', 'İ', 'J', 'K', 'L', 'M', 'N', 'O', 'Ö', 'P',
    'R', 'S', 'Ş', 'T', 'U', 'Ü', 'V', 'Y', 'Z',
  ];

  static const List<List<String>> qwertyRows = [
    ['Q', 'W', 'E', 'R', 'T', 'Y', 'U', 'I', 'O', 'P', 'Ğ', 'Ü'],
    ['A', 'S', 'D', 'F', 'G', 'H', 'J', 'K', 'L', 'Ş', 'İ'],
    ['Z', 'X', 'C', 'V', 'B', 'N', 'M', 'Ö', 'Ç'],
  ];

  /// Turkish-aware uppercase conversion (`i` -> `İ`, `ı` -> `I`).
  static String toUpperTr(String input) {
    final buffer = StringBuffer();
    for (final rune in input.runes) {
      final ch = String.fromCharCode(rune);
      switch (ch) {
        case 'i':
          buffer.write('İ');
          break;
        case 'ı':
          buffer.write('I');
          break;
        case 'ç':
          buffer.write('Ç');
          break;
        case 'ğ':
          buffer.write('Ğ');
          break;
        case 'ö':
          buffer.write('Ö');
          break;
        case 'ş':
          buffer.write('Ş');
          break;
        case 'ü':
          buffer.write('Ü');
          break;
        case 'â':
        case 'Â':
          buffer.write('A');
          break;
        case 'î':
        case 'Î':
          buffer.write('İ');
          break;
        case 'û':
        case 'Û':
          buffer.write('U');
          break;
        default:
          buffer.write(ch.toUpperCase());
      }
    }
    return buffer.toString();
  }

  /// Splits a 4-letter Turkish word into its 4 single-character strings.
  static List<String> lettersOf(String word) {
    return word.runes.map((r) => String.fromCharCode(r)).toList(growable: false);
  }

  /// Counts how many letter positions differ between two 4-letter words.
  static int diffCount(String a, String b) {
    final la = lettersOf(a);
    final lb = lettersOf(b);
    if (la.length != lb.length) return -1;
    var diff = 0;
    for (var i = 0; i < la.length; i++) {
      if (la[i] != lb[i]) diff++;
    }
    return diff;
  }

  /// Returns a new word with [index] replaced by [letter].
  static String replaceAt(String word, int index, String letter) {
    final letters = lettersOf(word);
    if (index < 0 || index >= letters.length) return word;
    letters[index] = toUpperTr(letter);
    return letters.join();
  }
}
