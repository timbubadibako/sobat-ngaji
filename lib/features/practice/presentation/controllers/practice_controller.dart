import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/practice_repository_impl.dart';
import '../../domain/entities/practice_item.dart';

/// UI state for Practice list search and filtering.
class PracticeState {
  const PracticeState({
    required this.items,
    this.query = '',
    this.filter = PracticeFilter.all,
  });

  final List<PracticeItem> items;
  final String query;
  final PracticeFilter filter;

  List<PracticeItem> get visibleItems {
    final normalizedQuery = query.trim().toLowerCase();

    return items.where((item) {
      final matchesFilter = switch (filter) {
        PracticeFilter.all => true,
        PracticeFilter.daily => item.isDaily,
        PracticeFilter.juz30 => item.surahNumber >= 78,
        PracticeFilter.focusDad => item.focus.contains('ض'),
        PracticeFilter.beginner => item.level == 'Beginner',
      };

      final matchesQuery =
          normalizedQuery.isEmpty ||
          item.surahName.toLowerCase().contains(normalizedQuery) ||
          item.ayahLabel.toLowerCase().contains(normalizedQuery) ||
          item.arabicName.contains(normalizedQuery);

      return matchesFilter && matchesQuery;
    }).toList();
  }

  PracticeState copyWith({
    List<PracticeItem>? items,
    String? query,
    PracticeFilter? filter,
  }) {
    return PracticeState(
      items: items ?? this.items,
      query: query ?? this.query,
      filter: filter ?? this.filter,
    );
  }
}

enum PracticeFilter {
  all('Semua'),
  daily('Daily'),
  juz30('Juz 30'),
  focusDad('Huruf ض'),
  beginner('Beginner');

  const PracticeFilter(this.label);

  final String label;
}

/// Loads Practice catalog and handles list intent.
class PracticeController extends AsyncNotifier<PracticeState> {
  @override
  Future<PracticeState> build() async {
    final items = await ref
        .watch(practiceRepositoryProvider)
        .loadPracticeItems();
    return PracticeState(items: items);
  }

  void search(String query) {
    final current = state.valueOrNull;
    if (current == null) {
      return;
    }
    state = AsyncData(current.copyWith(query: query));
  }

  void setFilter(PracticeFilter filter) {
    final current = state.valueOrNull;
    if (current == null) {
      return;
    }
    state = AsyncData(current.copyWith(filter: filter));
  }

  Future<void> refresh() async {
    state = const AsyncLoading<PracticeState>();
    state = await AsyncValue.guard(build);
  }
}

final practiceControllerProvider =
    AsyncNotifierProvider<PracticeController, PracticeState>(
      PracticeController.new,
    );

final practiceItemProvider = FutureProvider.family<PracticeItem, String>((
  ref,
  id,
) {
  return ref.watch(practiceRepositoryProvider).loadPracticeItem(id);
});

final completedPracticeIdsProvider = FutureProvider<Set<String>>((ref) {
  return ref.watch(practiceRepositoryProvider).loadCompletedPracticeIds();
});

class PracticeNeighbors {
  const PracticeNeighbors({this.previous, this.next});

  final PracticeItem? previous;
  final PracticeItem? next;
}

final practiceNeighborsProvider = FutureProvider.family<PracticeNeighbors, String>((
  ref,
  currentId,
) async {
  final items = await ref.watch(practiceRepositoryProvider).loadPracticeItems();
  final current = items.where((item) => item.id == currentId).firstOrNull;
  if (current == null) return const PracticeNeighbors();
  final currentIsLetter = current.tags.contains('letters');

  final siblings = items
      .where(
        (item) =>
            item.surahNumber == current.surahNumber &&
            item.tags.contains('letters') == currentIsLetter,
      )
      .toList()
    ..sort((left, right) {
      final byStart = (left.ayahNumberStart ?? 1 << 30).compareTo(
        right.ayahNumberStart ?? 1 << 30,
      );
      return byStart != 0 ? byStart : left.id.compareTo(right.id);
    });
  final index = siblings.indexWhere((item) => item.id == currentId);
  if (index < 0) return const PracticeNeighbors();
  return PracticeNeighbors(
    previous: index > 0 ? siblings[index - 1] : null,
    next: index + 1 < siblings.length ? siblings[index + 1] : null,
  );
});

final nextPracticeItemProvider = FutureProvider.family<PracticeItem?, String>((
  ref,
  currentId,
) async {
  final items = await ref.watch(practiceRepositoryProvider).loadPracticeItems();
  final currentIndex = items.indexWhere((item) => item.id == currentId);
  if (currentIndex < 0) return null;

  final current = items[currentIndex];
  final currentIsLetter = current.tags.contains('letters');
  final candidates = items
      .where(
        (item) =>
            item.id != current.id &&
            item.surahNumber == current.surahNumber &&
            item.tags.contains('letters') == currentIsLetter,
      )
      .toList();

  final currentEnd = current.ayahNumberEnd ?? current.ayahNumberStart;
  if (currentEnd != null) {
    candidates.sort(
      (left, right) => (left.ayahNumberStart ?? 1 << 30).compareTo(
        right.ayahNumberStart ?? 1 << 30,
      ),
    );
    for (final candidate in candidates) {
      final start = candidate.ayahNumberStart;
      if (start != null && start > currentEnd) return candidate;
    }
  }

  for (var index = currentIndex + 1; index < items.length; index++) {
    if (items[index].surahNumber == current.surahNumber &&
        items[index].tags.contains('letters') == currentIsLetter) {
      return items[index];
    }
  }
  return null;
});
