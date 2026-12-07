import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class LocalPhonemeMap {
  LocalPhonemeMap(Map<String, dynamic> values)
    : _values = values.map(
        (key, value) => MapEntry(_normalizeArabic(key), value.toString()),
      ),
      _stripped = _buildStrippedMap(values);

  final Map<String, String> _values;
  final Map<String, String> _stripped;

  static Map<String, String> _buildStrippedMap(Map<String, dynamic> values) {
    final map = <String, String>{};
    for (final entry in values.entries) {
      final stripped = stripArabic(entry.key);
      if (stripped.isNotEmpty && !map.containsKey(stripped)) {
        map[stripped] = entry.value.toString();
      }

      // Also decompose verse into individual single-word phonemes
      final rawArabicWords = stripped.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
      final phonemeWords = entry.value.toString().trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
      if (rawArabicWords.length == phonemeWords.length) {
        for (var i = 0; i < rawArabicWords.length; i++) {
          final wordKey = rawArabicWords[i];
          if (!map.containsKey(wordKey)) {
            map[wordKey] = phonemeWords[i];
          }
        }
      }
    }
    return map;
  }

  String? targetFor(String arabicText) {
    if (arabicText.trim().isEmpty) return null;

    // 1. Direct exact normalized match
    final direct = _values[_normalizeArabic(arabicText)];
    if (direct != null) return direct;

    // 2. Priority check: Dagger alif (\u0670) converted to regular alif 'ا' (e.g. مَـٰلِكِ -> مالك -> مَاالِكِ, ٱلْعَـٰلَمِينَ -> العالمين)
    if (arabicText.contains('\u0670')) {
      final daggerToAlif = stripArabicWithDagger(arabicText);
      final daggerMatch = _stripped[daggerToAlif];
      if (daggerMatch != null) return daggerMatch;
    }

    // 3. Diacritics-stripped skeleton match (standard diacritics removal)
    final stripped = stripArabic(arabicText);
    final strippedMatch = _stripped[stripped];
    if (strippedMatch != null) return strippedMatch;

    // 3. Multi-verse or multi-phrase greedy segmentation
    final words = stripped.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return null;

    final matchedPhonemes = <String>[];
    var idx = 0;
    while (idx < words.length) {
      var found = false;
      for (var end = words.length; end > idx; end--) {
        final chunk = words.sublist(idx, end).join(' ');
        final chunkPhoneme = _stripped[chunk];
        if (chunkPhoneme != null) {
          matchedPhonemes.add(chunkPhoneme);
          idx = end;
          found = true;
          break;
        }
      }
      if (!found) break;
    }

    if (matchedPhonemes.isNotEmpty && idx == words.length) {
      return matchedPhonemes.join(' ');
    }

    return null;
  }

  static String _normalizeArabic(String value) => value
      .replaceAll('\u0640', '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  static String stripArabic(String value) {
    return value
        .replaceAll(RegExp(r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED]'), '')
        .replaceAll('\u0640', '')
        .replaceAll(RegExp(r'[إأآٱ]'), 'ا')
        .replaceAll('ى', 'ي')
        .replaceAll('ة', 'ه')
        .replaceAll('ؤ', 'و')
        .replaceAll('ئ', 'ي')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static String stripArabicWithDagger(String value) {
    return value
        .replaceAll('\u0670', 'ا')
        .replaceAll(RegExp(r'[\u0610-\u061A\u064B-\u065F\u06D6-\u06ED]'), '')
        .replaceAll('\u0640', '')
        .replaceAll(RegExp(r'[إأآٱ]'), 'ا')
        .replaceAll('ى', 'ي')
        .replaceAll('ة', 'ه')
        .replaceAll('ؤ', 'و')
        .replaceAll('ئ', 'ي')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }
}

Map<String, dynamic> _decodePhonemeMap(String raw) =>
    jsonDecode(raw) as Map<String, dynamic>;

final localPhonemeMapProvider = FutureProvider<LocalPhonemeMap>((ref) async {
  final raw = await rootBundle.loadString(
    'assets/local_asr/model/quran_text2phoneme.json',
  );
  return LocalPhonemeMap(await compute(_decodePhonemeMap, raw));
});
