import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../shared/widgets/neo_glassy_ambient_background.dart';
import '../../domain/entities/mushaf_bookmark.dart';
import '../../domain/entities/page_reading_state.dart';
import '../../domain/entities/quran_page_model.dart';
import '../../domain/services/tajweed_colorizer.dart';
import '../../../local_asr/domain/entities/weighted_levenshtein_config.dart';
import '../../../local_asr/domain/local_model_state.dart';
import '../../../local_asr/presentation/local_model_controller.dart';
import '../../../evaluation/domain/entities/evaluation_result.dart';
import '../../../evaluation/presentation/widgets/word_detail_sheet.dart';
import '../controllers/mushaf_page_controller.dart';
import '../controllers/page_reading_controller.dart';
import '../widgets/bookmark_dialog_sheet.dart';
import '../widgets/discard_recitation_dialog.dart';
import '../widgets/mushaf_page_card.dart';
import '../widgets/mushaf_page_text_view.dart';
import '../widgets/page_recitation_summary_sheet.dart';
import '../widgets/research_telemetry_hud.dart';
import '../widgets/surah_flow_view.dart';

/// Full-screen Immersive Mushaf Reader:
/// - Edge-to-edge 15-line layout without restrictive frame box
/// - Single tap: toggle hide/show header & bottom controls (Focus mode)
/// - Tap word: floating glassy bubble feedback (tajwid hukum + audio)
/// - Bottom bar: floating mic button + clean tools
class MushafReaderScreen extends ConsumerStatefulWidget {
  const MushafReaderScreen({
    super.key,
    required this.initialPage,
  });

  final int initialPage;

  @override
  ConsumerState<MushafReaderScreen> createState() => _MushafReaderScreenState();
}

class _MushafReaderScreenState extends ConsumerState<MushafReaderScreen> {
  bool _showControls = true;
  bool _showResearchHUD = false;
  late final PageController _pageController;
  late final AudioPlayer _audioPlayer;
  bool _isPlayingAudio = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: widget.initialPage - 1);
    _audioPlayer = AudioPlayer();
    _audioPlayer.playerStateStream.listen((state) {
      if (mounted) {
        setState(() {
          _isPlayingAudio = state.playing && state.processingState != ProcessingState.completed;
        });
      }
    });

    // Pre-warm local ASR Zipformer engine & phoneme map
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(localModelControllerProvider.notifier).prepare();
    });
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _exportTelemetryCsv(
    MushafPageState pageState,
    PageReadingState readingState,
    PageReadingController readingController,
  ) async {
    final now = DateTime.now();
    final ts = now.toIso8601String();
    final rows = <String>[
      'timestamp,page,location,arabic_word,target_phoneme,detected_phoneme,similarity_pct,wld_cost,latency_ms,ram_mb,d1_sec,tempo_category,phonemes_per_sec,level,ai_status,teacher_label',
    ];

    String esc(String v) => '"${v.replaceAll('"', '""')}"';

    if (readingState.wordDetails.isEmpty) {
      rows.add([
        ts,
        pageState.pageNumber,
        '-',
        '-',
        esc(readingState.liveTargetPhoneme),
        esc(readingState.liveDetectedPhoneme),
        readingState.compositeScore,
        readingState.lastDpCost.toStringAsFixed(2),
        readingState.lastLatencyMs,
        readingState.ramUsageMb.toStringAsFixed(1),
        readingState.baselineD1Sec.toStringAsFixed(4),
        readingState.tempoCategory,
        readingState.phonemesPerSecond.toStringAsFixed(2),
        readingController.recitationLevel.name,
        readingState.compositeScore >= 80 ? 'passed' : 'needs_drill',
        '',
      ].join(','));
    } else {
      for (final d in readingState.wordDetails.values) {
        rows.add([
          ts,
          pageState.pageNumber,
          esc(d.location),
          esc(d.arabicText),
          esc(d.targetPhonemes),
          esc(d.detectedPhonemes),
          d.similarity.toStringAsFixed(2),
          readingState.lastDpCost.toStringAsFixed(2),
          readingState.lastLatencyMs,
          readingState.ramUsageMb.toStringAsFixed(1),
          readingState.baselineD1Sec.toStringAsFixed(4),
          readingState.tempoCategory,
          readingState.phonemesPerSecond.toStringAsFixed(2),
          readingController.recitationLevel.name,
          d.status.name,
          '',
        ].join(','));
      }
    }

    final csvContent = rows.join('\n');
    final fileName = 'sobat_ngaji_eval_${now.millisecondsSinceEpoch}.csv';
    String savedPath = '';

    try {
      Directory? targetDir;
      if (Platform.isAndroid) {
        final downloadDir = Directory('/storage/emulated/0/Download');
        if (await downloadDir.exists()) {
          targetDir = downloadDir;
        }
      }
      targetDir ??= await getExternalStorageDirectory() ??
          await getApplicationDocumentsDirectory();
      final file = File('${targetDir.path}/$fileName');
      await file.writeAsString(csvContent);
      savedPath = file.path;
    } catch (_) {
      final fallbackDir = await getApplicationDocumentsDirectory();
      final file = File('${fallbackDir.path}/$fileName');
      await file.writeAsString(csvContent);
      savedPath = file.path;
    }

    await Clipboard.setData(ClipboardData(text: csvContent));

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('CSV tersimpan & disalin: $savedPath'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  Future<void> _playAudioUrl(String url) async {
    try {
      await _audioPlayer.stop();
      await _audioPlayer.setUrl(url);
      await _audioPlayer.play();
    } catch (_) {}
  }

  Future<void> _toggleMurottalAudio(int surahNumber, int pageNumber) async {
    try {
      if (_isPlayingAudio) {
        await _audioPlayer.pause();
      } else {
        // Fallback quran audio stream jika belum ada url lokal
        final surahPad = surahNumber.toString().padLeft(3, '0');
        final url = 'https://download.quranicaudio.com/qdc/mishari_al_afasy/murattal/$surahPad.mp3';
        await _playAudioUrl(url);
      }
    } catch (_) {}
  }

  void _showQuickJumpSheet(BuildContext context, MushafPageController controller) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        int tempPage = ref.read(mushafPageControllerProvider).pageNumber;
        final pageInputController = TextEditingController(text: tempPage.toString());

        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 16,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Pindah Navigasi Halaman',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      context.push('/mushaf/index');
                    },
                    icon: const Icon(Icons.list_alt_rounded, size: 16, color: Color(0xFF1A56FF)),
                    label: const Text(
                      'Indeks Lengkap',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1A56FF),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Direct Page Input
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: pageInputController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Nomor Halaman (1 - 604)',
                        labelStyle: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: Color(0xFF1A56FF), width: 1.5),
                        ),
                      ),
                      onSubmitted: (val) {
                        final parsed = int.tryParse(val);
                        if (parsed != null && parsed >= 1 && parsed <= 604) {
                          Navigator.pop(ctx);
                          _jumpToPage(parsed);
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1A56FF),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      elevation: 0,
                    ),
                    onPressed: () {
                      final parsed = int.tryParse(pageInputController.text);
                      if (parsed != null && parsed >= 1 && parsed <= 604) {
                        Navigator.pop(ctx);
                        _jumpToPage(parsed);
                      }
                    },
                    child: const Text('Buka', style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'Lompat Cepat ke Juz',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 38,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: 30,
                  separatorBuilder: (c, i) => const SizedBox(width: 6),
                  itemBuilder: (_, idx) {
                    final juzNo = idx + 1;
                    final targetPage = ((juzNo - 1) * 20 + 2).clamp(1, 604);
                    return InkWell(
                      onTap: () {
                        Navigator.pop(ctx);
                        _jumpToPage(targetPage);
                      },
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Text(
                          'Juz $juzNo',
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _jumpToPage(int page) {
    ref.read(mushafPageControllerProvider.notifier).loadPage(page);
    _pageController.jumpToPage(page - 1);
  }

  void _onWordTapped(
    BuildContext context,
    QuranWord word,
    PageReadingState readingState,
    MushafPageController controller,
  ) {
    final evalStatus = readingState.wordEvaluations[word.location];
    final detail = readingState.wordDetails[word.location];

    if (evalStatus != null &&
        evalStatus != WordFeedbackStatus.pending &&
        evalStatus != WordFeedbackStatus.unrecited) {
      final highlightStatus = switch (evalStatus) {
        WordFeedbackStatus.passed => HighlightStatus.read,
        WordFeedbackStatus.tajweedWarn => HighlightStatus.needsCheck,
        WordFeedbackStatus.makhrajError => HighlightStatus.needsRetry,
        _ => HighlightStatus.needsCheck,
      };

      final segment = HighlightSegment(
        segment: word.textUthmani,
        status: highlightStatus,
        note: detail?.note ??
            (evalStatus == WordFeedbackStatus.passed
                ? 'Pelafalan makhraj & tajwid tepat.'
                : evalStatus == WordFeedbackStatus.tajweedWarn
                    ? 'Perlu diperhatikan: kejelasan harakat dan ketepatan mad/ghunnah.'
                    : 'Makhraj huruf kurang sesuai dengan target. Periksa kembali artikulasi huruf.'),
        expectedPhonemes: detail?.targetPhonemes,
        detectedPhonemes: detail?.detectedPhonemes,
      );

      WordDetailSheet.show(
        context,
        segment,
        wordLocation: word.location,
        level: ref.read(mushafPageControllerProvider).recitationLevel,
        onWordStatusUpdated: (updatedSeg) {
          final newFeedback = switch (updatedSeg.status) {
            HighlightStatus.read => WordFeedbackStatus.passed,
            HighlightStatus.needsCheck => WordFeedbackStatus.tajweedWarn,
            HighlightStatus.needsRetry => WordFeedbackStatus.makhrajError,
            _ => WordFeedbackStatus.passed,
          };
          ref.read(pageReadingControllerProvider.notifier).updateWordEvaluation(
            location: word.location,
            status: newFeedback,
            detail: WordEvaluationDetail(
              location: word.location,
              arabicText: word.textUthmani,
              status: newFeedback,
              targetPhonemes: updatedSeg.expectedPhonemes ?? word.textUthmani,
              detectedPhonemes: updatedSeg.detectedPhonemes ?? '',
              similarity: updatedSeg.status == HighlightStatus.read ? 92.0 : 50.0,
              note: updatedSeg.note,
            ),
          );
        },
      );
      if (word.audioUrl != null && word.audioUrl!.isNotEmpty) {
        _playAudioUrl(word.audioUrl!);
      }
    } else {
      controller.selectWord(word);
      if (word.audioUrl != null && word.audioUrl!.isNotEmpty) {
        _playAudioUrl(word.audioUrl!);
      }
    }
  }

  void _toggleControls() {
    setState(() => _showControls = !_showControls);
  }

  void _showDisplaySettingsSheet(BuildContext context, MushafPageController controller) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        final state = ref.watch(mushafPageControllerProvider);
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Pengaturan Tampilan Mushaf',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 16),
              // Pilihan Mode Tampilan: Mushaf Pojok 15-Baris vs Mode Alir Yasin
              const Text(
                'Format Bacaan',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Pilih format mushaf 15-baris atau kartu alir per-ayat',
                style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 10),
              SegmentedButton<MushafViewMode>(
                segments: const [
                  ButtonSegment<MushafViewMode>(
                    value: MushafViewMode.mushafFrame,
                    icon: Icon(Icons.menu_book_rounded, size: 16),
                    label: Text('Mushaf 15 Baris'),
                  ),
                  ButtonSegment<MushafViewMode>(
                    value: MushafViewMode.ayahList,
                    icon: Icon(Icons.view_stream_rounded, size: 16),
                    label: Text('Model Yasin'),
                  ),
                ],
                selected: {state.viewMode},
                onSelectionChanged: (newSelection) {
                  controller.setViewMode(newSelection.first);
                  Navigator.pop(ctx);
                },
                style: ButtonStyle(
                  visualDensity: VisualDensity.compact,
                  backgroundColor: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.selected)) {
                      return const Color(0xFF1A56FF);
                    }
                    return const Color(0xFFF1F5F9);
                  }),
                  foregroundColor: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.selected)) {
                      return Colors.white;
                    }
                    return const Color(0xFF0F172A);
                  }),
                ),
              ),
              const Divider(height: 24),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Pewarnaan Hukum Tajwid',
                  style: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w700, fontSize: 14),
                ),
                subtitle: const Text(
                  'Warnai teks Al-Qur\'an sesuai kaidah tajwid resmi',
                  style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                ),
                activeTrackColor: const Color(0xFF1A56FF),
                value: state.isTajweedAuto,
                onChanged: (_) {
                  controller.toggleTajweedAuto();
                  Navigator.pop(ctx);
                },
              ),
              const Divider(height: 24),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Terjemahan Bahasa Indonesia',
                  style: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w700, fontSize: 14),
                ),
                subtitle: const Text(
                  'Tampilkan arti ayat di bawah teks mushaf alir',
                  style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                ),
                activeTrackColor: const Color(0xFF1A56FF),
                value: state.showTranslation,
                onChanged: (_) {
                  controller.toggleTranslation();
                  Navigator.pop(ctx);
                },
              ),
              const Divider(height: 24),
              // Pemilih Level Kemahiran Tilawah (Adaptive Recitation Persona)
              const Text(
                'Tingkat Evaluasi AI (Adaptive Persona)',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Menyesuaikan ketatnya penalti makhraj dan toleransi tajwid',
                style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: RecitationLevel.values.map((lvl) {
                  final isSelected = state.recitationLevel == lvl;
                  final badgeColor = switch (lvl) {
                    RecitationLevel.beginner => const Color(0xFF059669),
                    RecitationLevel.intermediate => const Color(0xFF1A56FF),
                    RecitationLevel.advanced => const Color(0xFF7C3AED),
                  };

                  return ChoiceChip(
                    label: Text(
                      lvl.label,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                        color: isSelected ? Colors.white : badgeColor,
                      ),
                    ),
                    selected: isSelected,
                    selectedColor: badgeColor,
                    backgroundColor: badgeColor.withValues(alpha: 0.08),
                    side: BorderSide(color: isSelected ? badgeColor : badgeColor.withValues(alpha: 0.3)),
                    onSelected: (selected) {
                      if (selected) {
                        controller.setRecitationLevel(lvl);
                        Navigator.pop(ctx);
                      }
                    },
                  );
                }).toList(),
              ),
              const Divider(height: 24),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.menu_book_rounded, color: Color(0xFF1A56FF)),
                title: const Text(
                  'Panduan Tanda Waqaf',
                  style: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w700, fontSize: 14),
                ),
                subtitle: const Text(
                  'Lihat arti tanda lazim, jaiz, washal, dan saktah',
                  style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                ),
                trailing: const Icon(Icons.chevron_right_rounded, color: Color(0xFF94A3B8)),
                onTap: () {
                  Navigator.pop(ctx);
                  _showWaqafBottomSheet(context);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  _isPlayingAudio ? Icons.pause_circle_filled_rounded : Icons.headphones_rounded,
                  color: const Color(0xFF1A56FF),
                ),
                title: Text(
                  _isPlayingAudio ? 'Jeda Audio Murottal' : 'Putar Audio Murottal',
                  style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w700, fontSize: 14),
                ),
                subtitle: const Text(
                  'Dengarkan tilawah qari Syaikh Misyari Rasyid',
                  style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                ),
                trailing: const Icon(Icons.chevron_right_rounded, color: Color(0xFF94A3B8)),
                onTap: () {
                  Navigator.pop(ctx);
                  final pageData = ref.read(mushafPageControllerProvider).pageData.valueOrNull;
                  if (pageData != null) {
                    _toggleMurottalAudio(pageData.surahNumber, pageData.pageNumber);
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(mushafPageControllerProvider);
    final controller = ref.read(mushafPageControllerProvider.notifier);
    final readingState = ref.watch(pageReadingControllerProvider);
    final readingController = ref.read(pageReadingControllerProvider.notifier);

    ref.listen<PageReadingState>(pageReadingControllerProvider, (prev, next) {
      if (prev?.status != PageReadingStatus.completed && next.status == PageReadingStatus.completed) {
        if (next.emptyAudioWarning != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(next.emptyAudioWarning!),
              behavior: SnackBarBehavior.floating,
              backgroundColor: const Color(0xFFD97706),
            ),
          );
          return;
        }
        state.pageData.whenData((pageData) {
          showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            builder: (_) => PageRecitationSummarySheet(
              pageData: pageData,
              readingState: next,
              onClose: () {
                Navigator.pop(context);
                // Biarkan highlight evaluasi (hijau, kuning, merah) tetap tampil
                // pada teks mushaf agar pengguna dapat mengklik kata untuk inspeksi kesalahan.
              },
              onNextPage: () {
                Navigator.pop(context);
                readingController.resetReading();
                controller.nextPage();
                _pageController.nextPage(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOutCubic,
                );
              },
            ),
          );
        });
      }
    });

    final pageData = state.pageData.valueOrNull;
    final surahName = pageData?.surahName ?? 'Surah';
    final juzNumber = pageData?.juzNumber ?? 1;

    return PopScope(
      canPop: !readingState.isActive,
      onPopInvokedWithResult: (didPop, _) async {
        if (!didPop && readingState.isActive) {
          final shouldDiscard = await DiscardRecitationDialog.show(context);
          if (shouldDiscard && context.mounted) {
            readingController.resetReading();
            context.pop();
          }
        }
      },
      child: Scaffold(
        body: Stack(
          children: [
            // Background Neo-Glassy Ambient Orbs
            const Positioned.fill(
              child: NeoGlassyAmbientBackground(),
            ),

            SafeArea(
              child: Column(
                children: [
                  // 1. Top Bar
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOutCubic,
                    height: _showControls ? 64 : 0,
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 200),
                      opacity: _showControls ? 1.0 : 0.0,
                      child: SingleChildScrollView(
                        physics: const NeverScrollableScrollPhysics(),
                        child: _buildTopBar(
                          context,
                          surahName,
                          juzNumber,
                          state,
                          controller,
                          readingState,
                          readingController,
                        ),
                      ),
                    ),
                  ),

                  // 2. Swipeable Mushaf Canvas Area (Adaptive Single vs Open Book Spread + Side Debug Panel)
                  Expanded(
                    child: Padding(
                      // Margin bawah dinamis: saat bar tersembunyi (mode baca full) diberi bantalan 14px agar tidak mepet dasar layar
                      padding: EdgeInsets.only(bottom: _showControls ? 0 : 14),
                      child: LayoutBuilder(
                        builder: (ctx, constraints) {
                          final isWide = constraints.maxWidth >= 840;
                          final isDualSpread = isWide &&
                              !_showResearchHUD &&
                              state.viewMode == MushafViewMode.mushafFrame;

                          final mushafStack = Stack(
                            children: [
                              Positioned.fill(
                                child: GestureDetector(
                                  onTap: _toggleControls,
                                  behavior: HitTestBehavior.opaque,
                                  child: isDualSpread
                                      ? _buildDualBookSpreadView(
                                          state,
                                          controller,
                                          readingState,
                                          readingController,
                                        )
                                      : _buildSinglePageView(
                                          state,
                                          controller,
                                          readingState,
                                          readingController,
                                        ),
                                ),
                              ),

                              // Floating Word Feedback Bubble (hanya untuk mode Frame Mushaf Resmi)
                              if (state.viewMode == MushafViewMode.mushafFrame &&
                                  state.selectedWord != null &&
                                  !readingState.isActive)
                                Positioned(
                                  bottom: 84,
                                  left: 16,
                                  right: 16,
                                  child: _buildFloatingWordBubble(state.selectedWord!, controller),
                                ),

                              // 3. True Floating Island Dock (Melayang Murni di Atas Canvas)
                              Positioned(
                                bottom: 18,
                                left: 24,
                                right: 24,
                                child: AnimatedSlide(
                                  duration: const Duration(milliseconds: 250),
                                  curve: Curves.easeOutCubic,
                                  offset: _showControls ? Offset.zero : const Offset(0, 1.5),
                                  child: AnimatedOpacity(
                                    duration: const Duration(milliseconds: 200),
                                    opacity: _showControls ? 1.0 : 0.0,
                                    child: Center(
                                      child: _buildFloatingBottomBar(
                                        state,
                                        controller,
                                        readingState,
                                        readingController,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          );

                          if (!_showResearchHUD) {
                            return mushafStack;
                          }

                          final debugPanel = ResearchTelemetryHUD(
                            isActive: readingState.isActive,
                            latencyMs: readingState.lastLatencyMs,
                            dpCost: readingState.lastDpCost,
                            targetPhoneme: readingState.liveTargetPhoneme,
                            livePhoneme: readingState.liveDetectedPhoneme,
                            accuracyScore: readingState.compositeScore,
                            level: readingController.recitationLevel,
                            tempoCategory: readingState.tempoCategory,
                            phonemesPerSecond: readingState.phonemesPerSecond,
                            baselineD1Sec: readingState.baselineD1Sec,
                            thresholdMadSec: readingState.thresholdMadSec,
                            relativeMadRatio: readingState.relativeMadRatio,
                            madDurationPassed: readingState.madDurationPassed,
                            ramUsageMb: readingState.ramUsageMb,
                            wordDetails: readingState.wordDetails,
                            isSidePanel: isWide,
                            onLevelChanged: (lvl) {
                              readingController.setRecitationLevel(lvl);
                              setState(() {});
                            },
                            onExportCsv: () => _exportTelemetryCsv(
                              state,
                              readingState,
                              readingController,
                            ),
                            onClose: () => setState(() => _showResearchHUD = false),
                          );

                          if (isWide) {
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(child: mushafStack),
                                debugPanel,
                              ],
                            );
                          }

                          return Column(
                            children: [
                              debugPanel,
                              Expanded(child: mushafStack),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

  Widget _buildTopBar(
    BuildContext context,
    String surahName,
    int juzNumber,
    MushafPageState state,
    MushafPageController controller,
    PageReadingState readingState,
    PageReadingController readingController,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: Colors.transparent,
      child: Row(
        children: [
          // 1. Back Button (Div Putih Rapi 42x42)
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xFFE2E8F0),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: IconButton(
              icon: const Icon(Icons.arrow_back_rounded, size: 20),
              color: const Color(0xFF0F172A),
              padding: EdgeInsets.zero,
              onPressed: () async {
                if (readingState.isActive) {
                  final shouldDiscard = await DiscardRecitationDialog.show(context);
                  if (shouldDiscard && context.mounted) {
                    readingController.resetReading();
                    context.pop();
                  }
                } else {
                  context.pop();
                }
              },
            ),
          ),
          const SizedBox(width: 8),

          // 2. Focused Center Surah (Div Putih Rapi Terpusat)
          Expanded(
            child: InkWell(
              onTap: readingState.isActive
                  ? null
                  : () => _showQuickJumpSheet(context, controller),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                height: 42,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFFE2E8F0),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0F172A).withValues(alpha: 0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            surahName,
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                              letterSpacing: -0.3,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            'Halaman ${state.pageNumber} • Juz $juzNumber',
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!readingState.isActive)
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 20,
                        color: Color(0xFF64748B),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),

          // 3. Tombol Phoneme Debug HUD (Pameran / Riset)
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: _showResearchHUD
                  ? const Color(0xFFEFF6FF)
                  : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _showResearchHUD
                    ? const Color(0xFF1A56FF).withValues(alpha: 0.4)
                    : const Color(0xFFE2E8F0),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: IconButton(
              icon: const Icon(Icons.biotech_rounded, size: 20),
              color: _showResearchHUD
                  ? const Color(0xFF1A56FF)
                  : const Color(0xFF0F172A),
              padding: EdgeInsets.zero,
              tooltip: 'Panel Debug Fonem (Pameran)',
              onPressed: () => setState(() => _showResearchHUD = !_showResearchHUD),
            ),
          ),
          const SizedBox(width: 8),

          // 4. Tombol Simpan / Bookmark (Div Putih Rapi 42x42)
          Builder(
            builder: (ctx) {
              final isBookmarked = ref.watch(mushafBookmarkProvider.select(
                (bms) => bms.any((b) => b.pageNumber == state.pageNumber),
              ));
              final activeBookmark = ref.watch(mushafBookmarkProvider.select(
                (bms) {
                  try {
                    return bms.firstWhere((b) => b.pageNumber == state.pageNumber);
                  } catch (_) {
                    return null;
                  }
                },
              ));
              final ribbonColor = activeBookmark != null
                  ? Color(activeBookmark.category.colorValue)
                  : const Color(0xFF1A56FF);

              return Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: isBookmarked
                      ? ribbonColor.withValues(alpha: 0.12)
                      : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isBookmarked
                        ? ribbonColor.withValues(alpha: 0.4)
                        : const Color(0xFFE2E8F0),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0F172A).withValues(alpha: 0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: IconButton(
                  icon: Icon(
                    isBookmarked
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    size: 20,
                  ),
                  color: isBookmarked ? ribbonColor : const Color(0xFF0F172A),
                  padding: EdgeInsets.zero,
                  tooltip: isBookmarked ? 'Kelola Bookmark' : 'Tandai Halaman',
                  onPressed: () {
                    BookmarkDialogSheet.show(
                      context,
                      pageNumber: state.pageNumber,
                      surahNumber: state.pageData.valueOrNull?.surahNumber ?? 1,
                      surahName: surahName,
                    );
                  },
                ),
              );
            },
          ),
          const SizedBox(width: 8),

          // 4. Tombol Settings / Pengaturan Tampilan Mushaf (Div Putih Rapi 42x42)
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xFFE2E8F0),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: IconButton(
              icon: const Icon(Icons.tune_rounded, size: 20),
              color: const Color(0xFF0F172A),
              padding: EdgeInsets.zero,
              tooltip: 'Pengaturan Tampilan',
              onPressed: () => _showDisplaySettingsSheet(context, controller),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSinglePageView(
    MushafPageState state,
    MushafPageController controller,
    PageReadingState readingState,
    PageReadingController readingController,
  ) {
    return PageView.builder(
      controller: _pageController,
      itemCount: 604,
      reverse: true, // RTL
      physics: readingState.isActive
          ? const NeverScrollableScrollPhysics()
          : const PageScrollPhysics(),
      onPageChanged: (pageIndex) {
        controller.loadPage(pageIndex + 1);
      },
      itemBuilder: (context, index) {
        final targetPage = index + 1;
        final pageAsync = ref.watch(quranPageProvider(targetPage));

        return pageAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: Color(0xFF1A56FF)),
          ),
          error: (err, _) => Center(
            child: Text('Gagal memuat: $err'),
          ),
          data: (data) {
            if (state.viewMode == MushafViewMode.ayahList) {
              return SurahFlowView(
                pageData: data,
                wordColorOverrides: state.wordColorOverrides,
                isTajweedAuto: state.isTajweedAuto,
                showTranslation: state.showTranslation,
                selectedWord: state.selectedWord,
                onWordTap: (word) {
                  _onWordTapped(context, word, readingState, controller);
                },
                currentReadingLocation: readingState.currentWordLocation,
                wordEvaluations: readingState.wordEvaluations,
                wordDetails: readingState.wordDetails,
                onPlayAudioVerse: (verse) {
                  final surahPad = verse.surahNumber.toString().padLeft(3, '0');
                  final ayahPad = verse.verseNumber.toString().padLeft(3, '0');
                  final url = 'https://everyayah.com/data/Alafasy_128kbps/$surahPad$ayahPad.mp3';
                  _playAudioUrl(url);
                },
                onDrillAyah: (verse) {
                  if (readingState.isActive) {
                    readingController.stopReading();
                  } else {
                    readingController.startReading(data, targetVerse: verse);
                  }
                },
              );
            }

            return Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
              child: MushafPageCard(
                data: data,
                wordColorOverrides: state.wordColorOverrides,
                isTajweedAuto: state.isTajweedAuto,
                selectedWord: state.selectedWord,
                onWordTap: (word) {
                  _onWordTapped(context, word, readingState, controller);
                },
                currentReadingLocation: readingState.currentWordLocation,
                wordEvaluations: readingState.wordEvaluations,
                wordDetails: readingState.wordDetails,
                isOddPage: targetPage % 2 != 0,
                onOpenTajweedLegend: () =>
                    _showTajweedLegendBottomSheet(context),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildDualBookSpreadView(
    MushafPageState state,
    MushafPageController controller,
    PageReadingState readingState,
    PageReadingController readingController,
  ) {
    // Open Book Spread: Sisi Kanan = Ganjil (P), Sisi Kiri = Genap (P+1 atau P-1)
    final currentP = state.pageNumber;
    final int rightPage;
    final int leftPage;

    if (currentP % 2 != 0) {
      // Halaman aktif ganjil di kanan
      rightPage = currentP;
      leftPage = (currentP + 1 <= 604) ? currentP + 1 : currentP;
    } else {
      // Halaman aktif genap di kiri
      leftPage = currentP;
      rightPage = (currentP - 1 >= 1) ? currentP - 1 : currentP;
    }

    final rightAsync = ref.watch(quranPageProvider(rightPage));
    final leftAsync = (leftPage != rightPage)
        ? ref.watch(quranPageProvider(leftPage))
        : rightAsync;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Sisi Kiri: Halaman Genap (rapat ke lipatan tengah buku)
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 3, 4),
            child: leftAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: Color(0xFF1A56FF)),
              ),
              error: (err, _) => Center(
                child: Text('Gagal memuat: $err'),
              ),
              data: (data) => MushafPageCard(
                data: data,
                wordColorOverrides: state.wordColorOverrides,
                isTajweedAuto: state.isTajweedAuto,
                selectedWord: state.selectedWord,
                onWordTap: (word) {
                  _onWordTapped(context, word, readingState, controller);
                },
                currentReadingLocation: readingState.currentWordLocation,
                wordEvaluations: readingState.wordEvaluations,
                wordDetails: readingState.wordDetails,
                isOddPage: false,
                sheetAlignment: Alignment.centerRight,
                onOpenTajweedLegend: () =>
                    _showTajweedLegendBottomSheet(context),
              ),
            ),
          ),
        ),

        // Sisi Kanan: Halaman Ganjil (rapat ke lipatan tengah buku)
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(3, 4, 16, 4),
            child: rightAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: Color(0xFF1A56FF)),
              ),
              error: (err, _) => Center(
                child: Text('Gagal memuat: $err'),
              ),
              data: (data) => MushafPageCard(
                data: data,
                wordColorOverrides: state.wordColorOverrides,
                isTajweedAuto: state.isTajweedAuto,
                selectedWord: state.selectedWord,
                onWordTap: (word) {
                  _onWordTapped(context, word, readingState, controller);
                },
                currentReadingLocation: readingState.currentWordLocation,
                wordEvaluations: readingState.wordEvaluations,
                wordDetails: readingState.wordDetails,
                isOddPage: true,
                sheetAlignment: Alignment.centerLeft,
                onOpenTajweedLegend: () =>
                    _showTajweedLegendBottomSheet(context),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFloatingWordBubble(QuranWord word, MushafPageController controller) {
    final rule = TajweedColorizer.resolveRule(word);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.35),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Text(
            word.textUthmani,
            style: TextStyle(
              fontFamily: 'LPMQIsepMisbah',
              fontFamilyFallback: const ['Noto Naskh Arabic', 'Amiri'],
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: rule.color != const Color(0xFF1E293B) ? rule.color : Colors.white,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  rule.label,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  rule.explanation,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: Colors.white.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close_rounded, size: 18, color: Colors.white70),
            onPressed: () => controller.selectWord(null),
          ),
        ],
      ),
    );
  }

  Widget _buildMushafInnerFooter(int pageNumber) {
    final isOdd = pageNumber % 2 != 0; // Ganjil = Kanan, Genap = Kiri

    final cartoucheWidget = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF), // Electric Blue Light Tint
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: const Color(0xFF1A56FF).withValues(alpha: 0.28),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            '❖',
            style: TextStyle(fontSize: 10, color: Color(0xFF1A56FF)),
          ),
          const SizedBox(width: 5),
          Text(
            'Hal. $pageNumber',
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1A56FF),
            ),
          ),
          const SizedBox(width: 5),
          const Text(
            '❖',
            style: TextStyle(fontSize: 10, color: Color(0xFF1A56FF)),
          ),
        ],
      ),
    );

    final miniLegendWidget = GestureDetector(
      onTap: () => _showTajweedLegendBottomSheet(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: Colors.transparent,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            _MiniTajweedPill(
              label: 'Mad',
              bgColor: Color(0x1FEF4444),
              textColor: Color(0xFFDC2626),
              borderColor: Color(0x40EF4444),
            ),
            SizedBox(width: 4),
            _MiniTajweedPill(
              label: 'Ghunnah',
              bgColor: Color(0x24F59E0B),
              textColor: Color(0xFFD97706),
              borderColor: Color(0x48F59E0B),
            ),
            SizedBox(width: 4),
            _MiniTajweedPill(
              label: 'Ikhfa',
              bgColor: Color(0x2410B981),
              textColor: Color(0xFF059669),
              borderColor: Color(0x4810B981),
            ),
            SizedBox(width: 4),
            _MiniTajweedPill(
              label: 'Idgham',
              bgColor: Color(0x240EA5E9),
              textColor: Color(0xFF0284C7),
              borderColor: Color(0x480EA5E9),
            ),
          ],
        ),
      ),
    );

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: isOdd
          ? [miniLegendWidget, cartoucheWidget]
          : [cartoucheWidget, miniLegendWidget],
    );
  }

  void _showTajweedLegendBottomSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Panduan Warna Tajwid',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 14),
            _buildLegendItem('Mad Wajib / Jaiz (Merah)', 'Panjang 4-6 harakat', const Color(0xFFDC2626), const Color(0x1FEF4444)),
            _buildLegendItem('Ghunnah (Amber/Kuning)', 'Dengung 2 harakat pada Nun/Mim tasydid', const Color(0xFFD97706), const Color(0x24F59E0B)),
            _buildLegendItem('Ikhfa / Iqlab (Hijau)', 'Samar-samar dengan dengung', const Color(0xFF059669), const Color(0x2410B981)),
            _buildLegendItem('Idgham (Biru)', 'Meleburkan bunyi huruf', const Color(0xFF0284C7), const Color(0x240EA5E9)),
          ],
        ),
      ),
    );
  }

  Widget _buildLegendItem(String title, String desc, Color color, Color bgColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: color.withValues(alpha: 0.3)),
            ),
            child: Text(
              title,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              desc,
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF64748B),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showWaqafBottomSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Panduan Tanda Waqaf',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 14),
            _buildWaqafRow('مـ', 'Waqaf Lazim: Harus berhenti.'),
            _buildWaqafRow('قلى', 'Al-Waqfu Aula: Lebih utama berhenti.'),
            _buildWaqafRow('ج', 'Waqaf Jaiz: Boleh berhenti atau lanjut.'),
            _buildWaqafRow('صلى', 'Al-Washlu Aula: Lebih utama lanjut.'),
            _buildWaqafRow('لا', 'La Waqfa Fih: Jangan berhenti.'),
            _buildWaqafRow('∴ ∴', 'Mu\'anaqah: Berhenti di salah satu titik.'),
          ],
        ),
      ),
    );
  }

  Widget _buildWaqafRow(String mark, String desc) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 32,
            alignment: Alignment.center,
            child: Text(
              mark,
              style: const TextStyle(
                fontFamily: 'LPMQ',
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFFDC2626),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              desc,
              style: const TextStyle(fontSize: 13, color: Color(0xFF334155)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavArrowButton({
    required IconData icon,
    required VoidCallback onTap,
    required bool enabled,
    required String tooltip,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: enabled ? const Color(0xFFF1F5F9) : const Color(0xFFF8FAFC),
          ),
          child: Icon(
            icon,
            size: 22,
            color: enabled ? const Color(0xFF0F172A) : const Color(0xFFCBD5E1),
          ),
        ),
      ),
    );
  }

  Widget _buildFloatingBottomBar(
    MushafPageState state,
    MushafPageController controller,
    PageReadingState readingState,
    PageReadingController readingController,
  ) {
    final pageData = state.pageData.valueOrNull;
    final currentPage = state.pageNumber;
    final modelState = ref.watch(localModelControllerProvider);
    final isPreparingAi = readingState.isPreparing ||
        modelState.phase == LocalModelPhase.downloading ||
        modelState.phase == LocalModelPhase.verifying;
    // Pada mushaf standar RTL: halaman berikutnya bertambah (angka naik), mundur berkurang (angka turun)
    final canPrev = currentPage > 1;
    final canNext = currentPage < 604;

    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(36),
        border: Border.all(color: Colors.white.withValues(alpha: 0.95), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.12),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: const Color(0xFFE2E8F0).withValues(alpha: 0.6),
            blurRadius: 1,
            offset: const Offset(0, 0),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // 1. Sisi Kiri: Tombol Panah Mundur (<)
          _buildNavArrowButton(
            icon: Icons.chevron_left_rounded,
            tooltip: 'Halaman Sebelumnya (${currentPage > 1 ? currentPage - 1 : 1})',
            enabled: canPrev,
            onTap: () {
              if (canPrev) {
                _jumpToPage(currentPage - 1);
              }
            },
          ),

          // 2. Tengah: Kapsul Latihan AI dengan Wave Visualizer mini saat aktif
          GestureDetector(
            onTap: pageData != null && !isPreparingAi
                ? () {
                    if (readingState.isActive) {
                      readingController.stopReading();
                    } else {
                      readingController.startReading(pageData);
                    }
                  }
                : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                color: isPreparingAi
                    ? const Color(0xFF475569)
                    : (readingState.isActive
                        ? const Color(0xFFEF4444)
                        : (readingState.isCompleted ? const Color(0xFF10B981) : const Color(0xFF1A56FF))),
                boxShadow: [
                  BoxShadow(
                    color: (isPreparingAi
                            ? const Color(0xFF475569)
                            : (readingState.isActive
                                ? const Color(0xFFEF4444)
                                : (readingState.isCompleted ? const Color(0xFF10B981) : const Color(0xFF1A56FF))))
                        .withValues(alpha: 0.38),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isPreparingAi) ...[
                    const SizedBox(
                      width: 15,
                      height: 15,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Menyiapkan AI...',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ] else if (readingState.isActive) ...[
                    _MiniWaveVisualizer(spectrum: readingState.spectrum),
                    const SizedBox(width: 8),
                    _MiniHarakatBeatPills(
                      elapsed: readingState.elapsed,
                      baselineD1Sec: readingState.baselineD1Sec,
                      relativeMadRatio: readingState.relativeMadRatio,
                      madDurationPassed: readingState.madDurationPassed,
                    ),
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.stop_circle_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'Berhenti',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ] else if (readingState.isCompleted) ...[
                    const Icon(
                      Icons.replay_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Latihan Ulang',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ] else ...[
                    const Icon(
                      Icons.mic_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Mulai Latihan',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // 3. Sisi Kanan: Tombol Panah Maju (>)
          _buildNavArrowButton(
            icon: Icons.chevron_right_rounded,
            tooltip: 'Halaman Selanjutnya (${currentPage < 604 ? currentPage + 1 : 604})',
            enabled: canNext,
            onTap: () {
              if (canNext) {
                _jumpToPage(currentPage + 1);
              }
            },
          ),
        ],
      ),
    );
  }
}

class _MiniWaveVisualizer extends StatelessWidget {
  const _MiniWaveVisualizer({required this.spectrum});

  final List<double> spectrum;

  @override
  Widget build(BuildContext context) {
    final bars = spectrum.isNotEmpty ? spectrum : const [0.15, 0.35, 0.25, 0.45, 0.2];
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        for (var i = 0; i < bars.length && i < 6; i++) ...[
          _buildBar(bars[i]),
          if (i < 5) const SizedBox(width: 2.5),
        ],
      ],
    );
  }

  Widget _buildBar(double level) {
    final height = (4.0 + (level * 14.0)).clamp(4.0, 18.0);
    return Container(
      width: 2.8,
      height: height,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}

/// Mini Adaptive Harakat Beat Pills di dalam kapsul kontrol reader.
/// Kecepatan ketukan & status warna mengikuti normalisasi tempo pembaca (d1 & rasio mad >= 1.7x).
class _MiniHarakatBeatPills extends StatelessWidget {
  const _MiniHarakatBeatPills({
    required this.elapsed,
    this.baselineD1Sec = 0.0,
    this.relativeMadRatio = 0.0,
    this.madDurationPassed = true,
  });

  final Duration elapsed;
  final double baselineD1Sec;
  final double relativeMadRatio;
  final bool madDurationPassed;

  @override
  Widget build(BuildContext context) {
    // 1 ketukan = d1 riil pembaca (clamped 80ms..450ms; fallback 220ms sebelum terkalibrasi)
    final beatMs = baselineD1Sec > 0
        ? (baselineD1Sec * 1000).clamp(80.0, 450.0)
        : 220.0;
    final activeBeats = relativeMadRatio > 0
        ? (relativeMadRatio * 2.0).clamp(1.0, 4.0)
        : (((elapsed.inMilliseconds % (beatMs * 4).round()) / beatMs).clamp(0.0, 4.0));
    final metThreshold = relativeMadRatio >= 1.7 && madDurationPassed;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: metThreshold
              ? const Color(0xFF34D399).withValues(alpha: 0.7)
              : Colors.white.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 4; i++) ...[
            Container(
              width: 5,
              height: 10,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(2),
                color: (i + 1) <= activeBeats.ceil()
                    ? (metThreshold
                        ? const Color(0xFF34D399)
                        : (i < 2 ? const Color(0xFF38BDF8) : const Color(0xFFFBBF24)))
                    : Colors.white.withValues(alpha: 0.25),
              ),
            ),
            if (i < 3) const SizedBox(width: 2.5),
          ],
        ],
      ),
    );
  }
}

class _MiniTajweedPill extends StatelessWidget {
  const _MiniTajweedPill({
    required this.label,
    required this.bgColor,
    required this.textColor,
    required this.borderColor,
  });

  final String label;
  final Color bgColor;
  final Color textColor;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 8.5,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }
}
