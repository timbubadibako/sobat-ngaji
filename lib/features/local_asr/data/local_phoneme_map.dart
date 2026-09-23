import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class LocalPhonemeMap {
  LocalPhonemeMap(Map<String, dynamic> values)
    : _values = values.map(
        (key, value) => MapEntry(_normalizeArabic(key), value.toString()),
      );

  final Map<String, String> _values;

  String? targetFor(String arabicText) => _values[_normalizeArabic(arabicText)];

  static String _normalizeArabic(String value) => value
      .replaceAll('\u0640', '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

Map<String, dynamic> _decodePhonemeMap(String raw) =>
    jsonDecode(raw) as Map<String, dynamic>;

final localPhonemeMapProvider = FutureProvider<LocalPhonemeMap>((ref) async {
  final raw = await rootBundle.loadString(
    'assets/local_asr/model/quran_text2phoneme.json',
  );
  return LocalPhonemeMap(await compute(_decodePhonemeMap, raw));
});
