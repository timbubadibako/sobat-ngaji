import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'quran_index_screen.dart';

/// Legacy adapter: me-redirect langsung ke QuranIndexScreen
class MushafScreen extends ConsumerWidget {
  const MushafScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const QuranIndexScreen();
  }
}
