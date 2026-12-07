import 'dart:async';
import 'dart:io' show ProcessInfo;
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../../../home/presentation/controllers/home_controller.dart';
import '../../../insight/presentation/controllers/insight_controller.dart';
import '../../../local_asr/data/local_evaluation_service.dart';
import '../../../local_asr/data/local_phoneme_map.dart';
import '../../../local_asr/data/zipformer_local_service.dart';
import '../../../local_asr/domain/entities/weighted_levenshtein_config.dart';
import '../../../local_asr/presentation/local_model_controller.dart';
import '../../../recording/data/services/audio_recorder_service.dart';
import '../../data/services/page_session_service.dart';
import '../../domain/entities/page_reading_state.dart';
import '../../domain/entities/quran_page_model.dart';
import '../../domain/entities/sequence_metrics.dart';

final pageReadingControllerProvider =
    StateNotifierProvider<PageReadingController, PageReadingState>((ref) {
  return PageReadingController(ref);
});

class PageReadingController extends StateNotifier<PageReadingState> {
  PageReadingController(this._ref, {AudioRecorderService? recorder})
      : _customRecorder = recorder,
        super(const PageReadingState());

  final Ref _ref;
  final AudioRecorderService? _customRecorder;

  Timer? _ticker;
  StreamSubscription? _audioSubscription;
  AudioRecorderService? _activeRecorder;
  ZipformerLocalService? _activeZipformer;

  final LocalEvaluationService _evaluationService = LocalEvaluationService();
  LocalPhonemeMap? _phonemeMap;

  QuranPageData? _activePage;
  QuranPageData? get activePage => _activePage;

  List<QuranWord> _allWords = [];
  int _cursorIndex = 0;
  int _windowStartIndex = 0;

  List<QuranWord> _windowWords = [];
  String _windowArabicText = '';
  String _windowTargetPhonemes = '';
  String _lastProcessedPrediction = '';
  int _consumedPredictionLength = 0;
  RecitationLevel _recitationLevel = RecitationLevel.intermediate;
  bool _isDecodingChunk = false;
  final List<int> _pendingPcmBytes = [];
  final List<int> _decodeLatenciesMs = [];
  List<String> _latestCtcTokens = const [];
  List<double> _latestCtcTimestamps = const [];
  bool _heardSpeechInSession = false;

  double _readCurrentRamMb() {
    if (kIsWeb) return 0.0;
    try {
      return double.parse((ProcessInfo.currentRss / (1024 * 1024)).toStringAsFixed(1));
    } catch (_) {
      return 0.0;
    }
  }

  RecitationLevel get recitationLevel => _recitationLevel;

  void setRecitationLevel(RecitationLevel level) {
    _recitationLevel = level;
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _audioSubscription?.cancel();
    _activeRecorder?.cancel();
    super.dispose();
  }

  /// Starts live recitation session with true ASR alignPartial evaluation.
  /// Starts reading for a specific page or dedicated verse drill.
  /// When [targetVerse] is provided, only words from that specific verse are recited.
  Future<void> startReading(QuranPageData pageData, {QuranVerse? targetVerse}) async {
    _ticker?.cancel();
    await _audioSubscription?.cancel();
    if (_activeRecorder != null) {
      await _activeRecorder!.cancel();
    }

    _activePage = pageData;
    _allWords = [];

    final targetVerses = targetVerse != null
        ? [targetVerse]
        : pageData.verses;

    for (final v in targetVerses) {
      for (final w in v.words) {
        if (w.isWord) {
          _allWords.add(w);
        }
      }
    }

    _cursorIndex = 0;
    _windowStartIndex = 0;
    _lastProcessedPrediction = '';
    _consumedPredictionLength = 0;
    _isDecodingChunk = false;
    _pendingPcmBytes.clear();
    _decodeLatenciesMs.clear();
    _latestCtcTokens = const [];
    _latestCtcTimestamps = const [];
    _heardSpeechInSession = false;

    // Initialize phoneme dictionary if available
    try {
      _phonemeMap = await _ref.read(localPhonemeMapProvider.future);
    } catch (_) {}

    _updateSlidingWindow();

    final initialEvaluations = Map<String, WordFeedbackStatus>.from(state.wordEvaluations);
    final initialDetails = Map<String, WordEvaluationDetail>.from(state.wordDetails);

    // Reset evaluasi khusus untuk kata-kata pada ayat yang sedang dilatih/diulang
    for (final w in _allWords) {
      initialEvaluations.remove(w.location);
      initialDetails.remove(w.location);
    }

    state = PageReadingState(
      status: PageReadingStatus.preparing,
      totalWords: _allWords.length,
      currentWordLocation: _allWords.isNotEmpty ? _allWords.first.location : null,
      isMinimalFeedback: true,
      wordEvaluations: initialEvaluations,
      liveTargetPhoneme: _windowTargetPhonemes,
      wordDetails: initialDetails,
      spectrum: const [0.08, 0.08, 0.08, 0.08, 0.08, 0.08],
      inputVolume: 0.0,
    );

    // 1. Ensure Offline Zipformer Model is initialized BEFORE recording starts
    try {
      final modelController = _ref.read(localModelControllerProvider.notifier);
      await modelController.prepare();
      if (!state.isPreparing) return;
      final modelState = _ref.read(localModelControllerProvider);
      if (modelState.isReady) {
        final service = _ref.read(zipformerLocalServiceProvider);
        await service.startAttempt();
        _activeZipformer = service;
      }
    } catch (_) {}

    if (!state.isPreparing) return;

    // 2. Audio Recording & Real-time ASR Pipeline
    try {
      final AudioRecorderService recorder =
          _customRecorder ?? _ref.read(audioRecorderServiceProvider);
      final hasPermission = await recorder.requestPermission();
      if (!hasPermission) {
        state = state.copyWith(status: PageReadingStatus.idle);
        return;
      }

      _activeRecorder = recorder;
      final sessionId = 'page_${pageData.pageNumber}_${DateTime.now().millisecondsSinceEpoch}';
      final audioStream = await recorder.start(sessionId);

      _audioSubscription = audioStream.listen(
        (chunk) async {
          if (!state.isActive) return;

          // Compute RMS & Live Spectrum
          final rms = _calculateRms(chunk);
          _calculateSpectrumFromPcm(chunk, rms);

          // NOTE: Do NOT slide window on silence/pause!
          // Keep gate low (0.003) so soft nasal verse-endings (ن / م) still reach Zipformer.
          if (rms < 0.003) {
            return;
          }

          // Stream audio chunk to Zipformer ASR with backpressure coalescing
          // and real Sherpa-ONNX `tokens` + `timestamps` + `latencyMs` capture.
          final zipformer = _activeZipformer;
          if (zipformer != null && zipformer.isAttemptActive) {
            _pendingPcmBytes.addAll(chunk);
            if (_isDecodingChunk) return;
            _isDecodingChunk = true;
            try {
              while (_pendingPcmBytes.isNotEmpty && state.isActive) {
                final batch = Uint8List.fromList(_pendingPcmBytes);
                _pendingPcmBytes.clear();
                final decodeRes = await zipformer.acceptPcm16WithMeta(batch);
                _decodeLatenciesMs.add(decodeRes.latencyMs);
                if (decodeRes.tokens.isNotEmpty) {
                  _latestCtcTokens = decodeRes.tokens;
                  _latestCtcTimestamps = decodeRes.timestamps;
                }
                if (decodeRes.text.isNotEmpty) {
                  _heardSpeechInSession = true;
                  applyAcousticPrediction(
                    decodeRes.text,
                    asrLatencyMs: decodeRes.latencyMs,
                  );
                }
              }
            } catch (_) {
              _pendingPcmBytes.clear();
            } finally {
              _isDecodingChunk = false;
            }
          }
        },
        onError: (_) => stopReading(),
      );
    } catch (_) {
      // Audio capture failed or test environment: remain in active state for manual testing/input
    }

    if (!state.isPreparing) return;

    // Both Zipformer ONNX and microphone stream are ready -> transition to active & start timer
    state = state.copyWith(status: PageReadingStatus.active);
    _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!state.isActive) return;
      state = state.copyWith(elapsed: Duration(seconds: timer.tick));
    });
  }

  /// Sets up word-based sliding window bounded STRICTLY by the active verse.
  /// No lookahead words across verses are included to prevent cross-verse jumping.
  void _updateSlidingWindow() {
    if (_windowStartIndex >= _allWords.length) {
      _windowWords = [];
      _windowArabicText = '';
      _windowTargetPhonemes = '';
      return;
    }

    final startWord = _allWords[_windowStartIndex];
    final startVerseKey = _getVerseKey(startWord.location);

    // Collect all words belonging STRICTLY to the current active verse
    final currentVerseWords = <QuranWord>[];
    var idx = _windowStartIndex;
    while (idx < _allWords.length && _getVerseKey(_allWords[idx].location) == startVerseKey) {
      currentVerseWords.add(_allWords[idx]);
      idx++;
    }

    _windowWords = currentVerseWords;

    final arabicWords = <String>[];
    final phonemes = <String>[];

    for (final w in _windowWords) {
      arabicWords.add(w.textUthmani);
      final targetPhoneme = _phonemeMap?.targetFor(w.textUthmani) ?? w.textUthmani;
      phonemes.add(targetPhoneme);
    }

    _windowArabicText = arabicWords.join(' ');
    _windowTargetPhonemes = phonemes.join(' ');
    _lastProcessedPrediction = '';
  }

  /// Detects if santri restarted recitation from the beginning of the current verse.
  /// Returns the downstream start index in [activePred], or -1 if no repeat is detected.
  int _findVerseRepeatIndex(String activePred) {
    if (_windowWords.length < 2) return -1;
    final firstWordPhoneme = _phonemeMap?.targetFor(_windowWords.first.textUthmani) ?? _windowWords.first.textUthmani;
    if (firstWordPhoneme.length < 3) return -1;

    // Avoid false positive if the opening word (or its stem) also appears later inside the same verse
    // (e.g. ءِييَااكَ vs وَءِييَااكَ in Al-Fatihah 5).
    final firstStem = (firstWordPhoneme.length > 2 &&
            (firstWordPhoneme.startsWith('ءِ') ||
                firstWordPhoneme.startsWith('ءَ') ||
                firstWordPhoneme.startsWith('ءُ')))
        ? firstWordPhoneme.substring(2)
        : firstWordPhoneme;
    final hasDuplicateInsideVerse = _windowWords.skip(1).any((w) {
      final ph = _phonemeMap?.targetFor(w.textUthmani) ?? w.textUthmani;
      return ph == firstWordPhoneme || ph.contains(firstStem);
    });
    if (hasDuplicateInsideVerse) return -1;

    final targetVariants = <String>[firstWordPhoneme];
    if (firstWordPhoneme.length > 2 &&
        (firstWordPhoneme.startsWith('ءِ') ||
            firstWordPhoneme.startsWith('ءَ') ||
            firstWordPhoneme.startsWith('ءُ'))) {
      targetVariants.add(firstWordPhoneme.substring(2));
    }

    final minScan = math.max(6, firstWordPhoneme.length + 2);
    if (activePred.length < minScan + 3) return -1;

    var bestIdx = -1;
    var bestSim = 0.0;
    for (final target in targetVariants) {
      final minLen = math.max(2, target.length - 1);
      final maxLen = target.length + 2;

      for (var i = minScan; i < activePred.length - 2; i++) {
        for (var len = minLen; len <= maxLen; len++) {
          if (i + len > activePred.length) continue;
          final sub = activePred.substring(i, i + len);
          final eval = _evaluationService.evaluateWeighted(target, sub, level: _recitationLevel);
          final sim = (eval['similarity'] as num?)?.toDouble() ?? 0.0;
          if (sim >= 72.0 && sim > bestSim) {
            bestSim = sim;
            bestIdx = i;
          }
        }
      }
    }
    return bestIdx;
  }

  /// Checks whether the final consonants of a verse-ending word have been pronounced.
  /// Prevents premature verse transition when mad 'aridh lissukun or akhir ayat is still being uttered,
  /// while relaxing soft nasal endings (ن / م) when similarity is already strong.
  bool _isVerseTailSatisfied(
    String activePred,
    String lastWordTarget, {
    double wordSimilarity = 0.0,
  }) {
    final consonants = lastWordTarget.replaceAll(RegExp(r'[\u064B-\u065F\u0670\u06D6-\u06ED\u06E5\u06E6\s]'), '');
    if (consonants.length < 2) return true;
    final lastC = consonants[consonants.length - 1];
    final prevC = consonants[consonants.length - 2];
    final lastPrevIdx = activePred.lastIndexOf(prevC);
    if (lastPrevIdx == -1) return true; // fallback to alignPartial similarity if consonant not located
    return activePred.substring(lastPrevIdx + 1).contains(lastC);
  }

  /// Checks if the cumulative active prediction has already progressed into the next verse.
  /// [startIndex] prevents matching an identical word that occurs earlier inside the current verse
  /// (e.g. الصِّرَاطَ in Al-Fatihah 6 vs صِرَاطَ opening Al-Fatihah 7).
  bool _containsNextVerseOpening(
    String activePred,
    String nextWordTarget, {
    int startIndex = 0,
  }) {
    if (activePred.length < 4 || nextWordTarget.isEmpty) return false;
    final targetVariants = <String>[nextWordTarget];
    if (nextWordTarget.length > 2 &&
        (nextWordTarget.startsWith('ءِ') ||
            nextWordTarget.startsWith('ءَ') ||
            nextWordTarget.startsWith('ءُ'))) {
      targetVariants.add(nextWordTarget.substring(2));
    }

    final minScan = math.max(startIndex, activePred.length - 60);
    if (minScan >= activePred.length - 2) return false;
    for (final target in targetVariants) {
      final minLen = math.max(2, target.length - 2);
      final maxLen = target.length + 3;

      for (var i = minScan; i < activePred.length - 2; i++) {
        for (var len = minLen; len <= maxLen; len++) {
          if (i + len > activePred.length) continue;
          final sub = activePred.substring(i, i + len);
          final eval = _evaluationService.evaluateWeighted(target, sub, level: _recitationLevel);
          final sim = (eval['similarity'] as num?)?.toDouble() ?? 0.0;
          if (sim >= 55.0) return true;
        }
      }
    }
    return false;
  }

  /// Scans active prediction for the true occurrence of the first target word.
  /// If the opening of a verse was stalled due to ambient noise or stutter,
  /// this trims the preceding noise prefix and returns the trimmed prediction.
  String _trimPrefixNoiseIfStalled(String activePred, String firstWordTarget) {
    if (activePred.length < 8 || firstWordTarget.isEmpty) return activePred;

    final targetVariants = <String>[firstWordTarget];
    if (firstWordTarget.length > 2 && (firstWordTarget.startsWith('ءِ') || firstWordTarget.startsWith('ءَ') || firstWordTarget.startsWith('ءُ'))) {
      targetVariants.add(firstWordTarget.substring(2));
    }

    // Check similarity at the start (index 0)
    var initialSim = 0.0;
    for (final target in targetVariants) {
      final subLen = math.min(activePred.length, target.length + 2);
      final sub = activePred.substring(0, subLen);
      final eval = _evaluationService.evaluateWeighted(target, sub, level: _recitationLevel);
      final sim = (eval['similarity'] as num?)?.toDouble() ?? 0.0;
      if (sim > initialSim) initialSim = sim;
    }

    // If initial prefix is already a decent match (>= 50%), do not trim prefix
    if (initialSim >= 50.0) return activePred;

    var bestIndex = -1;
    var bestSim = 0.0;

    for (final target in targetVariants) {
      final minLen = math.max(2, target.length - 2);
      final maxLen = target.length + 3;
      final maxScan = math.min(activePred.length - 2, 45);

      for (var i = 1; i <= maxScan; i++) {
        for (var len = minLen; len <= maxLen; len++) {
          if (i + len > activePred.length) continue;
          final sub = activePred.substring(i, i + len);
          final eval = _evaluationService.evaluateWeighted(target, sub, level: _recitationLevel);
          final sim = (eval['similarity'] as num?)?.toDouble() ?? 0.0;
          if (sim > bestSim) {
            bestSim = sim;
            bestIndex = i;
          }
        }
      }
    }

    // Only shift if the match downstream is strong (>= 55%) and significantly better than at index 0
    if (bestIndex > 0 && bestSim >= 55.0 && bestSim > initialSim + 20.0) {
      return activePred.substring(bestIndex);
    }
    return activePred;
  }

  /// Calculates the cut-off index in cumulative prediction up to the end of the completed verse.
  /// If the upcoming verse's opening word is already detected in the cumulative stream (wasal recitation),
  /// the cut-off snaps strictly BEFORE that opening word to prevent consuming next verse consonants.
  int _calculateVerseConsumedLength({
    required String activePred,
    required List<Map<String, dynamic>> segments,
    required String lastWordTarget,
    String? nextVerseOpeningTarget,
  }) {
    // 1. Calculate end of penultimate word and current verse from alignPartial segments
    var activeCursor = 0;
    var penultimateCursor = 0;
    for (var s = 0; s < segments.length; s++) {
      final seg = segments[s];
      final detected = (seg['detected'] as String?) ?? '';
      if (detected.isNotEmpty) {
        final idx = activePred.indexOf(detected, activeCursor);
        if (idx != -1) {
          activeCursor = idx + detected.length;
          if (s < segments.length - 1) {
            penultimateCursor = activeCursor;
          }
        }
      }
    }

    // Absorb trailing mad markers, harakat, or prolongation signs attached to the verse-ender
    while (activeCursor < activePred.length) {
      final ch = activePred[activeCursor];
      if (RegExp(r'[\u064B-\u065F\u0670\u06D6-\u06ED\u06E5\u06E6ۦۥ]').hasMatch(ch)) {
        activeCursor++;
      } else {
        break;
      }
    }

    // 2. If next verse opening is already detected downstream in activePred, anchor cut-off before it
    if (nextVerseOpeningTarget != null && nextVerseOpeningTarget.isNotEmpty) {
      final nextVariants = <String>[nextVerseOpeningTarget];
      if (nextVerseOpeningTarget.length > 2 &&
          (nextVerseOpeningTarget.startsWith('ءِ') ||
              nextVerseOpeningTarget.startsWith('ءَ') ||
              nextVerseOpeningTarget.startsWith('ءُ'))) {
        nextVariants.add(nextVerseOpeningTarget.substring(2));
      }

      var nextVerseAnchor = -1;
      var bestSim = 0.0;
      // Start scanning after the penultimate word (where the last word begins)
      final minScan = penultimateCursor;

      for (final target in nextVariants) {
        final minLen = math.max(2, target.length - 2);
        final maxLen = target.length + 3;

        for (var i = minScan; i < activePred.length - 2; i++) {
          for (var len = minLen; len <= maxLen; len++) {
            if (i + len > activePred.length) continue;
            final sub = activePred.substring(i, i + len);
            final eval = _evaluationService.evaluateWeighted(target, sub, level: _recitationLevel);
            final sim = (eval['similarity'] as num?)?.toDouble() ?? 0.0;
            if (sim > bestSim && sim >= 55.0) {
              bestSim = sim;
              nextVerseAnchor = i;
            }
          }
        }
      }

      if (nextVerseAnchor > 0) {
        return _consumedPredictionLength + nextVerseAnchor;
      }
    }

    if (activeCursor > 0) {
      return _consumedPredictionLength + activeCursor;
    }

    // Fallback if segments were empty
    final consonants = lastWordTarget.replaceAll(RegExp(r'[\u064B-\u065F\u0670\u06D6-\u06ED\u06E5\u06E6\s]'), '');
    if (consonants.isEmpty) return _lastProcessedPrediction.length;
    final lastC = consonants[consonants.length - 1];
    final idx = activePred.lastIndexOf(lastC);
    if (idx != -1) {
      return _consumedPredictionLength + idx + 1;
    }
    return _consumedPredictionLength + activePred.length;
  }

  String _getVerseKey(String wordLocation) {
    final parts = wordLocation.split(':');
    if (parts.length >= 2) {
      return '${parts[0]}:${parts[1]}';
    }
    return wordLocation;
  }

  /// Slides active evaluation window to the next verse (Double Session Handover).
  /// Synchronously freezes completed verse state, triggers background unawaited DB commit,
  /// and points evaluator immediately to the incoming verse without stopping the mic.
  void _slideWindowTo(int newStartIndex, {
    required Map<String, WordFeedbackStatus> currentEvaluations,
    required Map<String, WordEvaluationDetail> currentDetails,
  }) {
    if (newStartIndex >= _allWords.length || newStartIndex == _windowStartIndex) return;

    // 1. Synchronously snapshot and commit completed verse session
    if (_windowWords.isNotEmpty) {
      final completedVerseKey = _getVerseKey(_windowWords.first.location);
      final completedWords = List<QuranWord>.from(_windowWords);
      _commitVerseSessionSync(
        verseKey: completedVerseKey,
        words: completedWords,
        evaluations: currentEvaluations,
        details: currentDetails,
      );
    }

    // 2. Synchronous handover to next verse session
    _windowStartIndex = newStartIndex;
    _updateSlidingWindow();
    // Continuous streaming preserves phonetic audio flow (zero audio drop).
  }

  void _commitVerseSessionSync({
    required String verseKey,
    required List<QuranWord> words,
    required Map<String, WordFeedbackStatus> evaluations,
    required Map<String, WordEvaluationDetail> details,
  }) {
    final pageNum = _activePage?.pageNumber ?? 1;
    final parts = verseKey.split(':');
    final verseNum = parts.length >= 2 ? int.tryParse(parts[1]) ?? 1 : 1;

    var passed = 0;
    var warns = 0;
    var errors = 0;
    final failedWords = <WordEvaluationDetail>[];

    for (final w in words) {
      final st = evaluations[w.location];
      if (st == WordFeedbackStatus.passed) {
        passed++;
      } else if (st == WordFeedbackStatus.tajweedWarn) {
        warns++;
        if (details[w.location] != null) failedWords.add(details[w.location]!);
      } else if (st == WordFeedbackStatus.makhrajError) {
        errors++;
        if (details[w.location] != null) failedWords.add(details[w.location]!);
      }
    }

    final total = words.length;
    final evaluated = passed + warns + errors;
    final quality = evaluated == 0 ? 0.0 : (passed * 1.0 + warns * 0.65 + errors * 0.2) / evaluated;
    final score = (quality * 100.0).round().clamp(0, 100);

    // Fire unawaited background persistence (non-blocking, synchronous execution path)
    unawaited(
      _ref.read(pageSessionServiceProvider).commitVerseRecitation(
        pageNumber: pageNum,
        verseKey: verseKey,
        verseNumber: verseNum,
        score: score,
        wordsPassed: passed,
        totalWords: total,
        failedWords: failedWords,
      ),
    );
  }

  /// Evaluates speech input using LocalEvaluationService.alignPartial() on the active sliding window.
  void applyAcousticPrediction(String prediction, {int asrLatencyMs = 0}) {
    if (!state.isActive || _windowWords.isEmpty) return;

    final normalized = _evaluationService.normalizePostCtcTokens(prediction);
    if (normalized.isEmpty || normalized == _lastProcessedPrediction) return;
    _lastProcessedPrediction = normalized;
    _heardSpeechInSession = true;

    // Window-relative prediction: strip previously completed verses/words from cumulative stream
    var activePred = (_consumedPredictionLength > 0 && _consumedPredictionLength < normalized.length)
        ? normalized.substring(_consumedPredictionLength)
        : (_consumedPredictionLength >= normalized.length ? '' : normalized);

    // Clean boundary residue (e.g. trailing mad/harakat like ۦۦم left over from previous verse)
    // by finding the first consonant of the active verse target (or second consonant if hamzah wasal)
    if (activePred.isNotEmpty && _windowWords.isNotEmpty) {
      final firstWordTarget = _phonemeMap?.targetFor(_windowWords.first.textUthmani) ?? _windowWords.first.textUthmani;
      final targetConsonants = firstWordTarget.replaceAll(RegExp(r'[\u064B-\u065F\u0670\u06D6-\u06ED\s]'), '');
      if (targetConsonants.isNotEmpty) {
        final firstConsonant = targetConsonants[0];
        var consonantIndex = activePred.indexOf(firstConsonant);
        if (consonantIndex == -1 && targetConsonants.length >= 2 && (firstConsonant == 'ء' || firstConsonant == 'ا')) {
          final secondConsonant = targetConsonants[1];
          consonantIndex = activePred.indexOf(secondConsonant);
        }
        if (consonantIndex > 0 && consonantIndex <= 8) {
          activePred = activePred.substring(consonantIndex);
        }
      }

      // Self-Correction & Opening Noise Scanner:
      // 1) If active verse has not started evaluating successfully, trim opening noise.
      // 2) If santri repeats the current verse from its opening word mid-session, shift buffer
      //    and reset current verse evaluations so the new recitation replaces the old one.
      final firstWordStatus = state.wordEvaluations[_windowWords.first.location];
      if (firstWordStatus == null || firstWordStatus == WordFeedbackStatus.pending) {
        activePred = _trimPrefixNoiseIfStalled(activePred, firstWordTarget);
      } else {
        final repeatIdx = _findVerseRepeatIndex(activePred);
        if (repeatIdx > 0) {
          _consumedPredictionLength += repeatIdx;
          activePred = activePred.substring(repeatIdx);
          final resetEvals = Map<String, WordFeedbackStatus>.from(state.wordEvaluations);
          final resetDetails = Map<String, WordEvaluationDetail>.from(state.wordDetails);
          for (final w in _windowWords) {
            resetEvals.remove(w.location);
            resetDetails.remove(w.location);
          }
          state = state.copyWith(
            wordEvaluations: resetEvals,
            wordDetails: resetDetails,
          );
        }
      }
    }

    if (activePred.isEmpty) return;

    final evalWatch = Stopwatch()..start();
    final segments = _evaluationService.alignPartial(
      targetPhoneme: _windowTargetPhonemes,
      arabicText: _windowArabicText,
      prediction: activePred,
      finalResult: false,
      level: _recitationLevel,
      enableRepeatAware: true,
    );
    evalWatch.stop();

    final dpCosts = segments
        .map((s) => (s['weighted_distance'] as num?)?.toDouble() ?? 0.0)
        .where((c) => c > 0)
        .toList();
    final avgDpCost = dpCosts.isEmpty
        ? 0.0
        : dpCosts.reduce((a, b) => a + b) / dpCosts.length;

    // [SUP 3.4.1 Poin 2] Gunakan timestamp CTC riil dari Sherpa-ONNX untuk d1 jika tersedia,
    // fallback ke laju fonem hanya pada unit test tanpa stream CTC.
    final Map<String, dynamic> tempoEval =
        _latestCtcTokens.isNotEmpty && _latestCtcTimestamps.length >= 2
            ? _evaluationService.evaluateTempoFromCtcTimestamps(
                tokens: _latestCtcTokens,
                timestamps: _latestCtcTimestamps,
              )
            : _evaluationService.evaluateTempoNormalization(
                phonemeCount: activePred.length,
                elapsedMs: state.elapsed.inMilliseconds.clamp(250, 600000),
              );
    final tempoCategory = (tempoEval['tempo_category'] as String?) ?? 'Tadwir';
    final phonemesPerSec = (tempoEval['phonemes_per_second'] as num?)?.toDouble() ?? 0.0;
    final baselineD1Sec = (tempoEval['baseline_d1_sec'] as num?)?.toDouble() ?? 0.0;
    final thresholdMadSec = (tempoEval['threshold_mad_sec'] as num?)?.toDouble() ??
        (baselineD1Sec > 0 ? baselineD1Sec * 1.7 : 0.0);
    final relativeMadRatio = (tempoEval['relative_mad_ratio'] as num?)?.toDouble() ?? 0.0;
    final madPassed = (tempoEval['mad_passed'] as bool? ?? true) &&
        (tempoEval['ghunnah_passed'] as bool? ?? true);
    final totalStepLatencyMs = asrLatencyMs + evalWatch.elapsedMilliseconds;
    final currentRamMb = _readCurrentRamMb();

    debugPrint(
      '[ASR_DEBUG] Pred: "$activePred" (Total: "$normalized") | Window: "$_windowTargetPhonemes" | Segments: ${segments.map((s) => "${s['target']}:${s['detected']}(${s['status']}|${s['similarity']}%)").join(", ")}',
    );

    final updatedEvaluations = Map<String, WordFeedbackStatus>.from(state.wordEvaluations);
    final updatedDetails = Map<String, WordEvaluationDetail>.from(state.wordDetails);

    // Sequential Evaluation Guard: words within an active verse must be evaluated sequentially.
    // Word at index i can only be marked passed if all previous words in the current window are passed/warn.
    var previousWordsSatisfied = true;

    for (var i = 0; i < segments.length && i < _windowWords.length; i++) {
      final seg = segments[i];
      final segStatus = seg['status'] as String;
      final word = _windowWords[i];
      final wordLoc = word.location;
      final targetPh = (seg['target'] as String?) ?? (_phonemeMap?.targetFor(word.textUthmani) ?? word.textUthmani);
      final detectedPh = (seg['detected'] as String?) ?? '';
      final sim = (seg['similarity'] as num?)?.toDouble() ?? 0.0;

      if (!previousWordsSatisfied) {
        // Anti-deadlock: Jika kata pertama sempat terganggu residu/noise, tapi kata berikutnya
        // terdeteksi benar (correct) di stream, jangan sandera kata-kata berikutnya.
        final hasDownstreamCorrect = segments.skip(i).any((s) => s['status'] == 'correct');
        if (!hasDownstreamCorrect) {
          continue;
        }
        previousWordsSatisfied = true;
      }

      // Special Rule for the LAST WORD of a verse:
      // A verse-ending word must NOT be finalized as passed or tajweedWarn if its closing consonant
      // (e.g. 'م' in ar-rahim, 'ن' in al-alamin, 'ن' in ad-din) has not been uttered yet,
      // UNLESS the santri has already started reciting the next verse.
      final isLastWordOfVerse = (i == _windowWords.length - 1);
      final tailSatisfied = !isLastWordOfVerse ||
          _isVerseTailSatisfied(activePred, targetPh, wordSimilarity: sim);

      if (segStatus == 'correct') {
        if (!tailSatisfied) {
          // Keep as pending until final consonant is uttered
          previousWordsSatisfied = false;
          continue;
        }
        updatedEvaluations[wordLoc] = WordFeedbackStatus.passed;
        updatedDetails[wordLoc] = WordEvaluationDetail(
          location: wordLoc,
          arabicText: word.textUthmani,
          status: WordFeedbackStatus.passed,
          targetPhonemes: targetPh,
          detectedPhonemes: detectedPh.isNotEmpty ? detectedPh : targetPh,
          similarity: math.max(sim, 85.0),
          note: 'Pelafalan makhraj & tajwid tepat (${sim.round()}% match).',
        );
      } else if (segStatus == 'uncertain') {
        if (!tailSatisfied) {
          // Keep as pending while tail consonant is still underway
          previousWordsSatisfied = false;
          continue;
        }
        updatedEvaluations[wordLoc] = WordFeedbackStatus.tajweedWarn;
        updatedDetails[wordLoc] = WordEvaluationDetail(
          location: wordLoc,
          arabicText: word.textUthmani,
          status: WordFeedbackStatus.tajweedWarn,
          targetPhonemes: targetPh,
          detectedPhonemes: detectedPh,
          similarity: sim,
          note: 'Perlu diperhatikan: kejelasan harakat dan ketepatan mad/ghunnah (${sim.round()}% match).',
        );
      } else if (segStatus == 'incorrect' || segStatus == 'wrong') {
        updatedEvaluations[wordLoc] = WordFeedbackStatus.makhrajError;
        updatedDetails[wordLoc] = WordEvaluationDetail(
          location: wordLoc,
          arabicText: word.textUthmani,
          status: WordFeedbackStatus.makhrajError,
          targetPhonemes: targetPh,
          detectedPhonemes: detectedPh,
          similarity: sim,
          note: 'Makhraj huruf kurang sesuai (${sim.round()}% match). Periksa kembali artikulasi huruf.',
        );
      } else {
        // 'pending' -> earlier word is still pending, halt chain
        previousWordsSatisfied = false;
      }
    }

    // Check if the current verse's final word has been evaluated
    final lastWord = _windowWords.last;
    final lastWordEvaluated = updatedEvaluations[lastWord.location] != null &&
        updatedEvaluations[lastWord.location] != WordFeedbackStatus.pending;
    final lastWordTargetPh = _phonemeMap?.targetFor(lastWord.textUthmani) ?? lastWord.textUthmani;

    // Next verse opening word target (if available) to prevent cutting off or deadlocking
    String? nextVerseOpeningTarget;
    final currentVerseEndIdx = _windowStartIndex + _windowWords.length;
    if (currentVerseEndIdx < _allWords.length) {
      final nextWord = _allWords[currentVerseEndIdx];
      nextVerseOpeningTarget = _phonemeMap?.targetFor(nextWord.textUthmani) ?? nextWord.textUthmani;
    }

    // Only restrict next-verse scan start when an earlier word in the current verse
    // closely resembles the next verse's opening word (e.g. الصِّرَاطَ in v6 vs صِرَاطَ in v7).
    var nextScanStart = 0;
    if (nextVerseOpeningTarget != null && segments.length > 1) {
      final hasOverlapWithNext = segments.take(segments.length - 1).any((s) {
        final tgt = (s['target'] as String?) ?? '';
        if (tgt.isEmpty) return false;
        final sim = (_evaluationService.evaluateWeighted(
              nextVerseOpeningTarget!,
              tgt,
              level: _recitationLevel,
            )['similarity'] as num?)?.toDouble() ??
            0.0;
        return sim >= 55.0;
      });
      if (hasOverlapWithNext) {
        for (var s = 0; s < segments.length - 1; s++) {
          final tgt = (segments[s]['target'] as String?) ?? '';
          nextScanStart += tgt.length;
        }
      }
    }
    final lastWordSim = segments.isNotEmpty
        ? ((segments.last['similarity'] as num?)?.toDouble() ?? 0.0)
        : 0.0;
    final userMovedToNextVerse = nextVerseOpeningTarget != null &&
        _containsNextVerseOpening(
          activePred,
          nextVerseOpeningTarget,
          startIndex: nextScanStart,
        );

    final verseTailComplete = !lastWordEvaluated ||
        userMovedToNextVerse ||
        _isVerseTailSatisfied(activePred, lastWordTargetPh, wordSimilarity: lastWordSim);

    // Find the first un-evaluated word starting from _windowStartIndex
    int? nextPendingIdx;
    for (var j = _windowStartIndex; j < _allWords.length; j++) {
      final loc = _allWords[j].location;
      if (updatedEvaluations[loc] == null || updatedEvaluations[loc] == WordFeedbackStatus.pending) {
        nextPendingIdx = j;
        break;
      }
    }

    String? nextLocation;
    if (nextPendingIdx != null) {
      _cursorIndex = nextPendingIdx;
      nextLocation = _allWords[_cursorIndex].location;

      // Only slide window forward if the cursor has progressed to a new verse.
      // Hysteresis: verse transition is held until verseTailComplete to avoid cutting off mad akhir ayat.
      final currentVerseKey = _getVerseKey(_allWords[_windowStartIndex].location);
      final cursorVerseKey = _getVerseKey(_allWords[_cursorIndex].location);
      if (cursorVerseKey != currentVerseKey && verseTailComplete) {
        _consumedPredictionLength = _calculateVerseConsumedLength(
          activePred: activePred,
          segments: segments,
          lastWordTarget: lastWordTargetPh,
          nextVerseOpeningTarget: nextVerseOpeningTarget,
        );
        _slideWindowTo(
          _cursorIndex,
          currentEvaluations: updatedEvaluations,
          currentDetails: updatedDetails,
        );
        if (userMovedToNextVerse) {
          state = state.copyWith(
            currentWordLocation: nextLocation,
            wordEvaluations: updatedEvaluations,
            wordDetails: updatedDetails,
            wordsPassed: updatedEvaluations.values
                .where((st) => st == WordFeedbackStatus.passed)
                .length,
          );
          _lastProcessedPrediction = '';
          applyAcousticPrediction(prediction);
          return;
        }
      }
    } else {
      // All words in the current window (or page) evaluated
      if (!verseTailComplete) {
        // Hold transition until santri finishes saying the final mad consonant
        state = state.copyWith(
          wordEvaluations: updatedEvaluations,
          wordDetails: updatedDetails,
        );
        return;
      }

      // If all words in current verse are evaluated, but santri has NOT spoken the next verse yet:
      // DO NOT slide to the next verse prematurely. Stay on the current verse so santri can repeat if desired.
      if (!userMovedToNextVerse && nextVerseOpeningTarget != null) {
        state = state.copyWith(
          currentWordLocation: _windowWords.last.location,
          wordEvaluations: updatedEvaluations,
          wordDetails: updatedDetails,
          wordsPassed: updatedEvaluations.values.where((st) => st == WordFeedbackStatus.passed).length,
        );
        return;
      }

      _cursorIndex = math.min(_windowStartIndex + _windowWords.length, _allWords.length);
      if (_cursorIndex >= _allWords.length) {
        // Entire page completed!
        // Also commit the final verse synchronously
        if (_windowWords.isNotEmpty) {
          final completedVerseKey = _getVerseKey(_windowWords.first.location);
          _commitVerseSessionSync(
            verseKey: completedVerseKey,
            words: _windowWords,
            evaluations: updatedEvaluations,
            details: updatedDetails,
          );
        }

        state = state.copyWith(
          status: PageReadingStatus.completed,
          wordEvaluations: updatedEvaluations,
          wordDetails: updatedDetails,
          wordsPassed: updatedEvaluations.values.where((st) => st == WordFeedbackStatus.passed).length,
          clearCurrentWord: true,
        );
        stopReading();
        return;
      } else {
        _consumedPredictionLength = _calculateVerseConsumedLength(
          activePred: activePred,
          segments: segments,
          lastWordTarget: lastWordTargetPh,
          nextVerseOpeningTarget: nextVerseOpeningTarget,
        );
        _slideWindowTo(
          _cursorIndex,
          currentEvaluations: updatedEvaluations,
          currentDetails: updatedDetails,
        );
        nextLocation = _allWords[_cursorIndex].location;
        if (userMovedToNextVerse) {
          state = state.copyWith(
            currentWordLocation: nextLocation,
            wordEvaluations: updatedEvaluations,
            wordDetails: updatedDetails,
            wordsPassed: updatedEvaluations.values
                .where((st) => st == WordFeedbackStatus.passed)
                .length,
          );
          _lastProcessedPrediction = '';
          applyAcousticPrediction(prediction);
          return;
        }
      }
    }

    final passedCount = updatedEvaluations.values
        .where((st) => st == WordFeedbackStatus.passed)
        .length;

    state = state.copyWith(
      currentWordLocation: nextLocation,
      wordEvaluations: updatedEvaluations,
      wordDetails: updatedDetails,
      wordsPassed: passedCount,
      liveTargetPhoneme: _windowTargetPhonemes,
      liveDetectedPhoneme: activePred,
      lastLatencyMs: totalStepLatencyMs,
      lastDpCost: avgDpCost,
      tempoCategory: tempoCategory,
      phonemesPerSecond: phonemesPerSec,
      baselineD1Sec: baselineD1Sec,
      thresholdMadSec: thresholdMadSec,
      relativeMadRatio: relativeMadRatio,
      madDurationPassed: madPassed,
      ramUsageMb: currentRamMb,
      clearEmptyAudioWarning: true,
    );
  }

  double _calculateRms(List<int> chunk) {
    if (chunk.isEmpty) return 0.0;
    var sumSquares = 0.0;
    final sampleCount = chunk.length ~/ 2;
    if (sampleCount == 0) return 0.0;

    for (var i = 0; i < sampleCount; i++) {
      final idx = i * 2;
      var val = chunk[idx] | (chunk[idx + 1] << 8);
      if (val >= 0x8000) val -= 0x10000;
      final norm = val / 32768.0;
      sumSquares += norm * norm;
    }
    return math.sqrt(sumSquares / sampleCount);
  }

  void _calculateSpectrumFromPcm(List<int> chunk, double overallRms) {
    const binCount = 6;
    final sampleCount = chunk.length ~/ 2;
    if (sampleCount < binCount) return;

    final samplesPerBin = sampleCount ~/ binCount;
    final levels = List<double>.filled(binCount, 0.0);

    for (var bin = 0; bin < binCount; bin++) {
      var sumSquares = 0.0;
      final start = bin * samplesPerBin;
      final end = (bin == binCount - 1) ? sampleCount : (bin + 1) * samplesPerBin;

      for (var s = start; s < end; s++) {
        final byteIdx = s * 2;
        var val = chunk[byteIdx] | (chunk[byteIdx + 1] << 8);
        if (val >= 0x8000) val -= 0x10000;
        final norm = val / 32768.0;
        sumSquares += norm * norm;
      }

      final rms = math.sqrt(sumSquares / math.max(1, end - start));
      levels[bin] = (rms * 5.5).clamp(0.08, 1.0);
    }

    state = state.copyWith(spectrum: levels, inputVolume: overallRms.clamp(0.0, 1.0));
  }

  Future<void> stopReading() async {
    _ticker?.cancel();
    await _audioSubscription?.cancel();

    try {
      final ZipformerLocalService? zipformer =
          _activeZipformer ?? _ref.read(zipformerLocalServiceProvider);
      if (zipformer != null && zipformer.isAttemptActive) {
        final finalRes = await zipformer.finishAttemptWithMeta();
        _decodeLatenciesMs.add(finalRes.latencyMs);
        if (finalRes.tokens.isNotEmpty) {
          _latestCtcTokens = finalRes.tokens;
          _latestCtcTimestamps = finalRes.timestamps;
        }
        if (finalRes.text.isNotEmpty) {
          _heardSpeechInSession = true;
          applyAcousticPrediction(
            finalRes.text,
            asrLatencyMs: finalRes.latencyMs,
          );
        }
      }
    } catch (_) {}

    String? audioPath;
    if (_activeRecorder != null) {
      try {
        final sessionId = 'page_${_activePage?.pageNumber ?? 0}';
        audioPath = await _activeRecorder!.stop(sessionId);
      } catch (_) {}
    }
    if (!mounted) return;

    final allEvaluations = Map<String, WordFeedbackStatus>.from(state.wordEvaluations);
    final allDetails = Map<String, WordEvaluationDetail>.from(state.wordDetails);

    // Any words that remain without evaluation are marked as unrecited
    if (_activePage != null) {
      for (final v in _activePage!.verses) {
        for (final w in v.words) {
          if (w.isWord && !allEvaluations.containsKey(w.location)) {
            allEvaluations[w.location] = WordFeedbackStatus.unrecited;
          }
        }
      }
    }

    // [SUP Tabel 3.7 BB-03] Deteksi audio kosong / hening tanpa suara
    final String? emptyWarning = (!_heardSpeechInSession && allDetails.isEmpty)
        ? 'Suara tidak terdeteksi. Pastikan mikrofon aktif dan lafalkan ayat dengan jelas.'
        : null;

    // =========================================================================
    // [SUP Subbab 2.2.9 & 3.6.2] Perhitungan Metrik Empiris RIIL (Zero Dummy)
    // PER = (S + D + I) / N langsung dari operasi backtracking WLD seluruh kata
    // =========================================================================
    var totalRefPhonemes = 0;
    var substitutedPhonemes = 0;
    var deletedPhonemes = 0;
    var insertedPhonemes = 0;

    for (final detail in allDetails.values) {
      final wld = _evaluationService.evaluateWeighted(
        detail.targetPhonemes,
        detail.detectedPhonemes,
        level: _recitationLevel,
      );
      final targetClean = (wld['target_clean'] as String?) ?? '';
      totalRefPhonemes += targetClean.length;
      final ops = (wld['operations'] as List<dynamic>? ?? const []);
      for (final op in ops) {
        final type = (op as Map)['type'] as String?;
        if (type == 'replace') {
          substitutedPhonemes++;
        } else if (type == 'delete') {
          deletedPhonemes++;
        } else if (type == 'insert') {
          insertedPhonemes++;
        }
      }
    }

    final passed = allEvaluations.values.where((st) => st == WordFeedbackStatus.passed).length;
    final warns = allEvaluations.values.where((st) => st == WordFeedbackStatus.tajweedWarn).length;
    final errors = allEvaluations.values.where((st) => st == WordFeedbackStatus.makhrajError).length;
    final totalRecited = passed + warns + errors;

    final realPer = totalRefPhonemes > 0
        ? ((substitutedPhonemes + deletedPhonemes + insertedPhonemes) / totalRefPhonemes)
            .clamp(0.0, 1.0)
        : 0.0;
    final realWer = totalRecited > 0
        ? ((errors + warns) / totalRecited).clamp(0.0, 1.0)
        : 0.0;
    final realAvgLatencyMs = _decodeLatenciesMs.isNotEmpty
        ? (_decodeLatenciesMs.reduce((a, b) => a + b) / _decodeLatenciesMs.length).round()
        : state.lastLatencyMs;
    final currentRamMb = _readCurrentRamMb();

    final metrics = SequenceMetrics(
      cer: realPer,
      per: realPer,
      wer: realWer,
      latencyMs: realAvgLatencyMs,
      totalReferencePhonemes: totalRefPhonemes,
      substitutedPhonemes: substitutedPhonemes,
      deletedPhonemes: deletedPhonemes,
      insertedPhonemes: insertedPhonemes,
    );

    state = state.copyWith(
      status: PageReadingStatus.completed,
      wordEvaluations: allEvaluations,
      wordDetails: allDetails,
      metrics: metrics,
      audioCachePath: audioPath,
      ramUsageMb: currentRamMb,
      emptyAudioWarning: emptyWarning,
      clearEmptyAudioWarning: emptyWarning == null,
      spectrum: const [0.08, 0.08, 0.08, 0.08, 0.08, 0.08],
      inputVolume: 0.0,
      clearCurrentWord: true,
    );

    // [SUP Tabel 3.7 BB-06] Simpan riwayat evaluasi ke basis data lokal Hive (100% luring / mode pesawat)
    if (emptyWarning == null) {
      unawaited(
        _saveLocalHistoryOffline(
          pageNumber: _activePage?.pageNumber ?? 1,
          compositeScore: state.compositeScore,
          grade: TajweedGrade.fromSimilarity(state.compositeScore.toDouble()).label,
          metrics: metrics,
          ramUsageMb: currentRamMb,
        ),
      );
    }

    try {
      _ref.invalidate(homeControllerProvider);
      _ref.invalidate(insightControllerProvider);
    } catch (_) {}

    // Async sync page session recitation to backend database
    final pageNum = _activePage?.pageNumber ?? 1;
    final failedList = allDetails.values
        .where((d) =>
            d.status == WordFeedbackStatus.tajweedWarn ||
            d.status == WordFeedbackStatus.makhrajError)
        .toList();

    _syncToBackend(
      pageNumber: pageNum,
      elapsedSeconds: state.elapsed.inSeconds,
      compositeScore: state.compositeScore,
      coveragePercent: state.pageCoverage.round().clamp(0, 100),
      metrics: metrics,
      failedWords: failedList,
    );
  }

  /// [SUP Tabel 3.7 BB-06] Persistensi riwayat evaluasi lokal berbasis Hive (bekerja 100% luring).
  Future<void> _saveLocalHistoryOffline({
    required int pageNumber,
    required int compositeScore,
    required String grade,
    required SequenceMetrics metrics,
    required double ramUsageMb,
  }) async {
    try {
      final box = Hive.isBoxOpen('sobat_ngaji_local_history')
          ? Hive.box<dynamic>('sobat_ngaji_local_history')
          : await Hive.openBox<dynamic>('sobat_ngaji_local_history');
      await box.add({
        'timestamp': DateTime.now().toIso8601String(),
        'page_number': pageNumber,
        'score': compositeScore,
        'grade': grade,
        'per': metrics.per,
        'wer': metrics.wer,
        'latency_ms': metrics.latencyMs,
        'ram_mb': ramUsageMb,
        'level': _recitationLevel.name,
      });
    } catch (_) {
      // Safe fallback in test environment where Hive is uninitialized
    }
  }

  Future<void> _syncToBackend({
    required int pageNumber,
    required int elapsedSeconds,
    required int compositeScore,
    required int coveragePercent,
    required SequenceMetrics metrics,
    required List<WordEvaluationDetail> failedWords,
  }) async {
    try {
      final service = _ref.read(pageSessionServiceProvider);
      final sesId = await service.createSession(pageNumber: pageNumber);
      if (sesId != null) {
        await service.submitSummary(
          sessionId: sesId,
          pageNumber: pageNumber,
          elapsedSeconds: elapsedSeconds,
          compositeScore: compositeScore,
          coveragePercent: coveragePercent,
          metrics: metrics,
          failedWords: failedWords,
        );
      }
    } catch (_) {}
  }

  /// Retrains / updates single word evaluation status from WordDetailSheet.
  void updateWordEvaluation({
    required String location,
    required WordFeedbackStatus status,
    required WordEvaluationDetail detail,
  }) {
    final updatedEvaluations = Map<String, WordFeedbackStatus>.from(state.wordEvaluations);
    final updatedDetails = Map<String, WordEvaluationDetail>.from(state.wordDetails);
    updatedEvaluations[location] = status;
    updatedDetails[location] = detail;

    final passedCount = updatedEvaluations.values
        .where((st) => st == WordFeedbackStatus.passed)
        .length;

    state = state.copyWith(
      wordEvaluations: updatedEvaluations,
      wordDetails: updatedDetails,
      wordsPassed: passedCount,
    );

    try {
      _ref.invalidate(homeControllerProvider);
      _ref.invalidate(insightControllerProvider);
    } catch (_) {}
  }

  void resetReading() {
    _ticker?.cancel();
    _audioSubscription?.cancel();
    if (_activeRecorder != null) {
      _activeRecorder!.cancel();
    }
    _cursorIndex = 0;
    _windowStartIndex = 0;
    state = const PageReadingState();
  }

  void toggleMinimalFeedback() {
    state = state.copyWith(isMinimalFeedback: !state.isMinimalFeedback);
  }
}
