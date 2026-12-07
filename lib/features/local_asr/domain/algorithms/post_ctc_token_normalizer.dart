/// Post-CTC token normalization performed strictly in code (without altering `tokens.txt`).
/// Strips qalqalah marker `ڇ` (ID 35) and special diacritics (`ۜ`, `ؙ`, `۪`)
/// so base consonants are evaluated cleanly during WLD scoring.
abstract final class PostCtcTokenNormalizer {
  static final RegExp _stripRegex = RegExp(r'[\sڇؙ۪ۜ]+');

  static String normalize(String value) => value.replaceAll(_stripRegex, '');
}
