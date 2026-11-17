import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Label kategori bookmark
enum BookmarkCategory {
  khatamTarget('Target Khatam', 0xFF059669),
  favoriteAyah('Ayat Favorit / Renungan', 0xFF1A56FF),
  memorization('Hafalan / Muroja\'ah', 0xFFD97706),
  teacherAssignment('Batas Setoran Guru', 0xFF7C3AED);

  const BookmarkCategory(this.label, this.colorValue);
  final String label;
  final int colorValue;
}

/// Model Bookmark Mushaf
class MushafBookmark {
  const MushafBookmark({
    required this.id,
    required this.pageNumber,
    required this.surahNumber,
    required this.surahName,
    required this.category,
    required this.createdAt,
    this.note,
  });

  final String id;
  final int pageNumber;
  final int surahNumber;
  final String surahName;
  final BookmarkCategory category;
  final DateTime createdAt;
  final String? note;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'pageNumber': pageNumber,
      'surahNumber': surahNumber,
      'surahName': surahName,
      'category': category.name,
      'createdAt': createdAt.toIso8601String(),
      'note': note,
    };
  }

  factory MushafBookmark.fromMap(Map<String, dynamic> map) {
    return MushafBookmark(
      id: map['id'] as String,
      pageNumber: map['pageNumber'] as int,
      surahNumber: map['surahNumber'] as int,
      surahName: map['surahName'] as String,
      category: BookmarkCategory.values.firstWhere(
        (c) => c.name == map['category'],
        orElse: () => BookmarkCategory.khatamTarget,
      ),
      createdAt: DateTime.parse(map['createdAt'] as String),
      note: map['note'] as String?,
    );
  }

  String toJson() => jsonEncode(toMap());
  factory MushafBookmark.fromJson(String source) =>
      MushafBookmark.fromMap(jsonDecode(source) as Map<String, dynamic>);
}

/// Controller Bookmark berbasis StateNotifier & in-memory / storage
class MushafBookmarkController extends StateNotifier<List<MushafBookmark>> {
  MushafBookmarkController() : super(const []) {
    _initDefaults();
  }

  void _initDefaults() {
    // Default bookmark awal
    state = [
      MushafBookmark(
        id: 'bm-fatihah-1',
        pageNumber: 1,
        surahNumber: 1,
        surahName: 'Al-Fatihah',
        category: BookmarkCategory.khatamTarget,
        createdAt: DateTime.now().subtract(const Duration(days: 2)),
        note: 'Awal tilawah harian',
      ),
    ];
  }

  bool isPageBookmarked(int pageNumber) {
    return state.any((bm) => bm.pageNumber == pageNumber);
  }

  MushafBookmark? getBookmarkForPage(int pageNumber) {
    try {
      return state.firstWhere((bm) => bm.pageNumber == pageNumber);
    } catch (_) {
      return null;
    }
  }

  void addBookmark({
    required int pageNumber,
    required int surahNumber,
    required String surahName,
    required BookmarkCategory category,
    String? note,
  }) {
    // Hapus bookmark lama di halaman sama jika ada
    final filtered = state.where((b) => b.pageNumber != pageNumber).toList();
    final newBookmark = MushafBookmark(
      id: 'bm-${DateTime.now().millisecondsSinceEpoch}',
      pageNumber: pageNumber,
      surahNumber: surahNumber,
      surahName: surahName,
      category: category,
      createdAt: DateTime.now(),
      note: note,
    );
    state = [newBookmark, ...filtered];
  }

  void removeBookmark(String id) {
    state = state.where((b) => b.id != id).toList();
  }

  void toggleBookmark({
    required int pageNumber,
    required int surahNumber,
    required String surahName,
    BookmarkCategory category = BookmarkCategory.khatamTarget,
  }) {
    if (isPageBookmarked(pageNumber)) {
      state = state.where((b) => b.pageNumber != pageNumber).toList();
    } else {
      addBookmark(
        pageNumber: pageNumber,
        surahNumber: surahNumber,
        surahName: surahName,
        category: category,
      );
    }
  }
}

final mushafBookmarkProvider =
    StateNotifierProvider<MushafBookmarkController, List<MushafBookmark>>((ref) {
  return MushafBookmarkController();
});
