import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/quran_page_repository.dart';
import '../../domain/entities/quran_page_model.dart';
import '../../../local_asr/domain/entities/weighted_levenshtein_config.dart';

enum MushafViewMode {
  mushafFrame, // Tampilan Bingkai Mushaf Resmi Kemenag
  ayahList, // Daftar Ayat & Pewarnaan Kalimat
}

class MushafPageState {
  const MushafPageState({
    required this.pageNumber,
    required this.pageData,
    this.wordColorOverrides = const {},
    this.isTajweedAuto = true,
    this.showTranslation = true,
    this.viewMode = MushafViewMode.ayahList,
    this.recitationLevel = RecitationLevel.intermediate,
    this.selectedWord,
  });

  final int pageNumber;
  final AsyncValue<QuranPageData> pageData;
  final Map<String, Color> wordColorOverrides;
  final bool isTajweedAuto;
  final bool showTranslation;
  final MushafViewMode viewMode;
  final RecitationLevel recitationLevel;
  final QuranWord? selectedWord;

  MushafPageState copyWith({
    int? pageNumber,
    AsyncValue<QuranPageData>? pageData,
    Map<String, Color>? wordColorOverrides,
    bool? isTajweedAuto,
    bool? showTranslation,
    MushafViewMode? viewMode,
    RecitationLevel? recitationLevel,
    QuranWord? selectedWord,
    bool clearSelectedWord = false,
  }) {
    return MushafPageState(
      pageNumber: pageNumber ?? this.pageNumber,
      pageData: pageData ?? this.pageData,
      wordColorOverrides: wordColorOverrides ?? this.wordColorOverrides,
      isTajweedAuto: isTajweedAuto ?? this.isTajweedAuto,
      showTranslation: showTranslation ?? this.showTranslation,
      viewMode: viewMode ?? this.viewMode,
      recitationLevel: recitationLevel ?? this.recitationLevel,
      selectedWord: clearSelectedWord ? null : (selectedWord ?? this.selectedWord),
    );
  }
}

final quranPageProvider = FutureProvider.family<QuranPageData, int>((ref, pageNumber) async {
  final repo = ref.watch(quranPageRepositoryProvider);
  return repo.getPage(pageNumber);
});

final mushafPageControllerProvider =
    StateNotifierProvider<MushafPageController, MushafPageState>((ref) {
  final repository = ref.watch(quranPageRepositoryProvider);
  return MushafPageController(repository, ref);
});

class MushafPageController extends StateNotifier<MushafPageState> {
  MushafPageController(this._repository, this._ref)
      : super(const MushafPageState(
          pageNumber: 4, // Default to Page 4 (Al-Baqarah 17-24 as in user screenshot)
          pageData: AsyncValue.loading(),
        )) {
    loadPage(4);
  }

  final QuranPageRepository _repository;
  final Ref _ref;

  Future<void> loadPage(int page) async {
    final clampedPage = page.clamp(1, 604);
    state = state.copyWith(
      pageNumber: clampedPage,
      clearSelectedWord: true,
    );

    // Preload surrounding pages (prev, current, next) cache in parallel
    _ref.read(quranPageProvider(clampedPage));
    if (clampedPage > 1) {
      _ref.read(quranPageProvider(clampedPage - 1));
    }
    if (clampedPage < 604) {
      _ref.read(quranPageProvider(clampedPage + 1));
    }

    try {
      final data = await _repository.getPage(clampedPage);
      if (mounted && state.pageNumber == clampedPage) {
        state = state.copyWith(
          pageData: AsyncValue.data(data),
        );
      }
    } catch (err, stack) {
      if (mounted && state.pageNumber == clampedPage) {
        state = state.copyWith(
          pageData: AsyncValue.error(err, stack),
        );
      }
    }
  }

  void nextPage() {
    if (state.pageNumber < 604) {
      loadPage(state.pageNumber + 1);
    }
  }

  void prevPage() {
    if (state.pageNumber > 1) {
      loadPage(state.pageNumber - 1);
    }
  }

  void setViewMode(MushafViewMode mode) {
    state = state.copyWith(viewMode: mode);
  }

  void setRecitationLevel(RecitationLevel level) {
    state = state.copyWith(recitationLevel: level);
  }

  void selectWord(QuranWord? word) {
    state = state.copyWith(selectedWord: word, clearSelectedWord: word == null);
  }

  /// Change the color of a specific word by location (e.g. "2:17:1").
  void setWordColor(String location, Color? color) {
    final newOverrides = Map<String, Color>.from(state.wordColorOverrides);
    if (color == null || color == const Color(0xFF1E293B)) {
      newOverrides.remove(location);
    } else {
      newOverrides[location] = color;
    }
    state = state.copyWith(wordColorOverrides: newOverrides);
  }

  /// Change color for all words in a verse (sentence coloring).
  void setAyahColor(QuranVerse verse, Color? color) {
    final newOverrides = Map<String, Color>.from(state.wordColorOverrides);
    for (final word in verse.words) {
      if (word.isWord) {
        if (color == null || color == const Color(0xFF1E293B)) {
          newOverrides.remove(word.location);
        } else {
          newOverrides[word.location] = color;
        }
      }
    }
    state = state.copyWith(wordColorOverrides: newOverrides);
  }

  /// Toggle automatic Tajweed detection rule coloring.
  void toggleTajweedAuto() {
    state = state.copyWith(isTajweedAuto: !state.isTajweedAuto);
  }

  /// Toggle terjemahan ayat bahasa Indonesia.
  void toggleTranslation() {
    state = state.copyWith(showTranslation: !state.showTranslation);
  }

  /// Clear all custom colors.
  void clearAllColors() {
    state = state.copyWith(wordColorOverrides: {});
  }
}
