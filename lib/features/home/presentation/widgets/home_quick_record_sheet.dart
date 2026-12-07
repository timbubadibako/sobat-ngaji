import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../app/theme.dart';
import '../../../evaluation/presentation/controllers/evaluation_controller.dart';
import '../../../evaluation/presentation/widgets/ayah_highlight_card.dart';
import '../../../local_asr/presentation/local_model_controller.dart';
import '../../../practice/presentation/controllers/practice_controller.dart';
import '../../../recording/domain/entities/recording_state.dart';
import '../../../recording/presentation/controllers/recording_controller.dart';
import '../../../recording/presentation/widgets/inline_evaluation.dart';
import '../../../recording/presentation/widgets/microphone_permission_card.dart';
import '../../../recording/presentation/widgets/recording_panel.dart';
import 'stacked_practice_cards.dart';

/// Reusable practice recording & evaluation sheet.
/// Uses the canonical [recordingControllerProvider] & standard design components.
class HomeQuickRecordSheet extends ConsumerStatefulWidget {
  const HomeQuickRecordSheet({
    required this.item,
    required this.onOpenDetail,
    super.key,
  });

  final PracticeCardItem item;
  final VoidCallback onOpenDetail;

  static Future<void> show(
    BuildContext context, {
    required PracticeCardItem item,
    required VoidCallback onOpenDetail,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => HomeQuickRecordSheet(
        item: item,
        onOpenDetail: onOpenDetail,
      ),
    );
  }

  @override
  ConsumerState<HomeQuickRecordSheet> createState() => _HomeQuickRecordSheetState();
}

class _HomeQuickRecordSheetState extends ConsumerState<HomeQuickRecordSheet> {
  bool _persistedCompleted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.item.id.isNotEmpty) {
        ref.read(recordingControllerProvider.notifier).prepare(widget.item.id);
      }
    });
  }

  void _persistIfPassed(int score) {
    if (_persistedCompleted || score < 75 || widget.item.id.isEmpty) return;
    _persistedCompleted = true;
    unawaited(() async {
      try {
        final client = Supabase.instance.client;
        final user = client.auth.currentUser;
        if (user != null) {
          await client.from('practice_sessions').insert({
            'user_id': user.id,
            'practice_item_id': widget.item.id,
            'status': 'completed',
            'score': score,
            'phoneme_accuracy': score.toDouble(),
            'fluency_score': score.toDouble(),
            'feedback_text': 'Evaluasi Quick Drill.',
          });
          ref.invalidate(completedPracticeIdsProvider);
        }
      } catch (_) {}
    }());
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final recordingState = ref.watch(recordingControllerProvider);
    final localModelState = ref.watch(localModelControllerProvider);
    final resultId = recordingState.resultId;
    final evaluationState = resultId == null || resultId.isEmpty
        ? null
        : ref.watch(evaluationResultProvider(resultId));

    // Auto sync to practice_sessions when evaluation passes
    evaluationState?.whenData((res) {
      _persistIfPassed(res.matchScore);
    });

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.88,
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Color(0x1F000000),
            blurRadius: 24,
            offset: Offset(0, -6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: const Color(0xFFE2E8F0),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Header Category & Detail Shortcut
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  item.category,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1A56FF),
                  ),
                ),
              ),
              InkWell(
                onTap: () {
                  Navigator.pop(context);
                  widget.onOpenDetail();
                },
                borderRadius: BorderRadius.circular(8),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Layar Penuh',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF64748B),
                        ),
                      ),
                      SizedBox(width: 4),
                      Icon(
                        Icons.open_in_new_rounded,
                        size: 14,
                        color: Color(0xFF64748B),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Title
          Text(
            item.title.replaceAll('\n', ' • '),
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
              letterSpacing: -0.3,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 12),

          // Scrollable Body (Verse showcase + RecordingPanel + InlineEvaluation)
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                // Arabic Target Focus Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    children: [
                      Text(
                        item.drillArabic.isNotEmpty ? item.drillArabic : item.title,
                        textDirection: TextDirection.rtl,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: 'LPMQIsepMisbah',
                          fontFamilyFallback: ['Noto Naskh Arabic', 'Amiri'],
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                          height: 1.4,
                        ),
                      ),
                      if (item.drillLatin.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          item.drillLatin,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            fontStyle: FontStyle.italic,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Permission Warning Card if needed
                if (recordingState.status == RecordingStatus.permissionRequired) ...[
                  MicrophonePermissionCard(
                    onOpenSettings: () => ref
                        .read(recordingControllerProvider.notifier)
                        .openPermissionSettings(),
                  ),
                  const SizedBox(height: 14),
                ],

                // Evaluation Result Module (Canonical Design: ScoreRing + Breakdown + Highlight)
                if (evaluationState != null) ...[
                  evaluationState.when(
                    loading: () => const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      ),
                    ),
                    error: (e, _) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        'Evaluasi belum selesai: $e',
                        style: const TextStyle(fontSize: 12, color: AppColors.error),
                      ),
                    ),
                    data: (res) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        InlineEvaluation(result: res),
                        const SizedBox(height: 12),
                        AyahHighlightCard(result: res),
                        const SizedBox(height: 14),
                      ],
                    ),
                  ),
                ],

                // Canonical Recording Control Panel (Waveform + Mic hold/tap + Timer)
                RecordingPanel(
                  state: recordingState,
                  localReady: localModelState.isReady,
                  onStart: () => ref
                      .read(recordingControllerProvider.notifier)
                      .start(item.id),
                  onStop: () =>
                      ref.read(recordingControllerProvider.notifier).stop(),
                  onCancel: () => ref
                      .read(recordingControllerProvider.notifier)
                      .cancelAttempt(),
                  onRetry: () =>
                      ref.read(recordingControllerProvider.notifier).reset(),
                  onRetryUpload: () => ref
                      .read(recordingControllerProvider.notifier)
                      .retrySubmission(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Bottom Close Action
          FilledButton(
            onPressed: () => Navigator.pop(context),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF0F172A),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 0,
            ),
            child: const Text(
              'Tutup',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
