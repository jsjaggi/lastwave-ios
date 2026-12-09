import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/prefs.dart';
import '../player/playback_service.dart';
import 'equalizer_models.dart';

/// Provider for the 10-band Equalizer and Studio Master Clarity controller.
final equalizerProvider =
    StateNotifierProvider<EqualizerNotifier, EqualizerState>((ref) {
  final prefs = ref.watch(prefsProvider);
  final playback = ref.watch(playbackServiceProvider.notifier);
  return EqualizerNotifier(prefs, playback);
});

class EqualizerNotifier extends StateNotifier<EqualizerState> {
  final Prefs _prefs;
  final PlaybackService _playback;

  EqualizerNotifier(this._prefs, this._playback)
      : super(const EqualizerState()) {
    _loadFromPrefs();
  }

  void _loadFromPrefs() {
    final enabled = _prefs.equalizerEnabled;
    final presetName = _prefs.equalizerPreset;
    final studioClarityEnabled = _prefs.studioClarityEnabled;
    final clarityPresetKey = _prefs.studioClarityPreset;
    final mode = _prefs.equalizerMode == EqualizerState.modeParametric
        ? EqualizerState.modeParametric
        : EqualizerState.mode10Band;
    final parametricBands =
        parseParametricBands(_prefs.parametricBands) ?? const [];
    var parametricPresetName = _prefs.parametricPreset;
    if (ParametricEqPresets.byName(parametricPresetName) == null) {
      parametricPresetName = ParametricEqPresets.customName;
    }

    List<double> gains = EqualizerPresets.flat.gainsDb;
    final storedGainsRaw = _prefs.equalizerGains;
    if (storedGainsRaw.isNotEmpty) {
      final parsed = storedGainsRaw
          .split(',')
          .map((s) => double.tryParse(s.trim()))
          .whereType<double>()
          .toList();
      if (parsed.length == eqBandFreqsHz.length) {
        gains = parsed.map((g) => g.clamp(-eqMaxGainDb, eqMaxGainDb)).toList();
      }
    } else {
      final found = EqualizerPresets.byName(presetName);
      if (found != null) {
        gains = found.gainsDb;
      }
    }

    state = EqualizerState(
      enabled: enabled,
      presetName: presetName,
      gainsDb: gains,
      studioClarityEnabled: studioClarityEnabled,
      clarityPresetKey: clarityPresetKey,
      mode: mode,
      parametricBands: parametricBands,
      parametricPresetName: parametricPresetName,
      parametricPreampDb: _prefs.parametricPreampDb.clamp(
        peqMinPreampDb,
        0.0,
      ),
    );

    _applyToPlayer();
  }

  Future<void> setEnabled(bool enabled) async {
    state = state.copyWith(enabled: enabled);
    await _prefs.setEqualizerEnabled(enabled);
    await _applyToPlayer();
  }

  Future<void> toggleEnabled() async {
    await setEnabled(!state.enabled);
  }

  Future<void> applyPreset(EqPreset preset) async {
    state = state.copyWith(
      enabled: true,
      presetName: preset.name,
      gainsDb: List.of(preset.gainsDb),
    );
    await _prefs.setEqualizerEnabled(true);
    await _prefs.setEqualizerPreset(preset.name);
    await _prefs.setEqualizerGains(state.gainsDb.join(','));
    await _applyToPlayer();
  }

  Future<void> setBandGain(int bandIndex, double gainDb) async {
    if (bandIndex < 0 || bandIndex >= eqBandFreqsHz.length) return;
    final clamped = gainDb.clamp(-eqMaxGainDb, eqMaxGainDb);
    final nextGains = List<double>.from(state.gainsDb);
    nextGains[bandIndex] = double.parse(clamped.toStringAsFixed(1));

    state = state.copyWith(
      enabled: true,
      presetName: EqualizerPresets.customName,
      gainsDb: nextGains,
    );

    await _prefs.setEqualizerEnabled(true);
    await _prefs.setEqualizerPreset(EqualizerPresets.customName);
    await _prefs.setEqualizerGains(nextGains.join(','));
    await _applyToPlayer();
  }

  Future<void> setStudioClarityEnabled(bool enabled) async {
    state = state.copyWith(studioClarityEnabled: enabled);
    await _prefs.setStudioClarityEnabled(enabled);
    await _applyToPlayer();
  }

  Future<void> toggleStudioClarity() async {
    await setStudioClarityEnabled(!state.studioClarityEnabled);
  }

  Future<void> setClarityPreset(String key) async {
    state = state.copyWith(
      clarityPresetKey: key,
      studioClarityEnabled: true,
    );
    await _prefs.setStudioClarityPreset(key);
    await _prefs.setStudioClarityEnabled(true);
    await _applyToPlayer();
  }

  Future<void> setClarityTarget(ClarityPreset target) async {
    await setClarityPreset(target.key);
  }

  Future<void> setPreset(String presetName) async {
    final preset = EqualizerPresets.byName(presetName);
    if (preset != null) {
      await applyPreset(preset);
    }
  }

  Future<void> reset() async {
    await applyPreset(EqualizerPresets.flat);
  }

  // -- Parametric EQ ---------------------------------------------------------

  Future<void> setEqMode(String mode) async {
    final next = mode == EqualizerState.modeParametric
        ? EqualizerState.modeParametric
        : EqualizerState.mode10Band;
    state = state.copyWith(mode: next);
    await _prefs.setEqualizerMode(next);
    await _applyToPlayer();
  }

  Future<void> setParametricPreamp(double db) async {
    final clamped = db.clamp(peqMinPreampDb, 0.0);
    state = state.copyWith(
      parametricPreampDb: double.parse(clamped.toStringAsFixed(1)),
    );
    await _prefs.setParametricPreampDb(state.parametricPreampDb);
    await _applyToPlayer();
  }

  Future<void> updateParametricBand(
    int index, {
    int? freqHz,
    double? gainDb,
    double? q,
    bool? enabled,
  }) async {
    if (index < 0 || index >= state.parametricBands.length) return;
    final band = state.parametricBands[index].copyWith(
      freqHz: freqHz == null
          ? null
          : freqHz.clamp(peqMinFreqHz, peqMaxFreqHz).round(),
      gainDb: gainDb?.clamp(-peqMaxGainDb, peqMaxGainDb),
      q: q?.clamp(peqMinQ, peqMaxQ),
      enabled: enabled,
    );
    final next = List<ParametricBand>.from(state.parametricBands);
    next[index] = band;
    await _storeParametricBands(
      next,
      presetName: ParametricEqPresets.customName,
    );
  }

  Future<void> addParametricBand() async {
    if (state.parametricBands.length >= peqMaxBands) return;
    // Place a new band at 1 kHz with 0 dB gain so it is audible only after
    // the user shapes it; default Q matches the Android PEQ default.
    final next = List<ParametricBand>.from(state.parametricBands)
      ..add(const ParametricBand(
        freqHz: 1000,
        gainDb: 0.0,
        q: peqDefaultQ,
      ));
    await _storeParametricBands(
      next,
      presetName: ParametricEqPresets.customName,
    );
  }

  Future<void> removeParametricBand(int index) async {
    if (index < 0 || index >= state.parametricBands.length) return;
    final next = List<ParametricBand>.from(state.parametricBands)
      ..removeAt(index);
    await _storeParametricBands(next);
  }

  Future<void> applyParametricPreset(ParametricEqPreset preset) async {
    await _storeParametricBands(
      List.of(preset.bands),
      presetName: preset.name,
      enable: true,
    );
  }

  Future<void> resetParametric() async {
    await applyParametricPreset(ParametricEqPresets.flat);
  }

  Future<void> _storeParametricBands(
    List<ParametricBand> bands, {
    String? presetName,
    bool enable = false,
  }) async {
    state = state.copyWith(
      enabled: enable ? true : state.enabled,
      parametricBands: bands,
      parametricPresetName:
          presetName ?? state.parametricPresetName,
    );
    await _prefs.setParametricBands(
      jsonEncode(bands.map((b) => b.toJson()).toList()),
    );
    if (presetName != null) {
      await _prefs.setParametricPreset(presetName);
    }
    if (enable) {
      await _prefs.setEqualizerEnabled(true);
    }
    await _applyToPlayer();
  }

  Future<void> _applyToPlayer() async {
    final af = _formatMpvFilter(state);
    try {
      await _playback.setAudioFilter(af);
    } catch (error, stackTrace) {
      // A failed optional DSP update must not crash the player screen.
      // Keep the selected curve in prefs/state so it can be retried later.
      debugPrint('LastWave equalizer update failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  static String _formatMpvFilter(EqualizerState s) {
    if (s.isParametric) {
      if (!s.enabled) return '';
      return _formatParametric(s);
    }

    // iOS uses the lightweight 10-band portion of libmpv's lavfi chain.
    // The optional Studio Clarity crystalizer and limiter are intentionally
    // excluded from the mobile graph: some bundled FFmpeg builds do not ship
    // those filters, and one unavailable filter can reject the entire chain.
    if (Platform.isIOS && !s.enabled) return '';
    if (!Platform.isIOS && !s.isProcessingActive) return '';

    final gains = Platform.isIOS
        ? s.gainsDb
        : s.combinedGainsDb;
    if (gains.every((g) => g.abs() < 0.05)) return '';

    final filters = <String>[];
    // Reserve digital headroom before applying positive band gains.
    var maxBoost = 0.0;
    for (final g in gains) {
      if (g > maxBoost) maxBoost = g;
    }
    final shift = maxBoost > 0.05 ? maxBoost : 0.0;
    for (int i = 0; i < eqBandFreqsHz.length; i++) {
      final freq = eqBandFreqsHz[i];
      final gain = gains[i] - shift;
      if (gain.abs() < 0.05) continue;
      filters.add('equalizer=f=$freq:t=o:w=1:g=${gain.toStringAsFixed(1)}');
    }

    if (Platform.isIOS) {
      // A uniform positive gain is removed by the headroom shift above.
      // In that case the resulting curve is flat, so do not send libmpv an
      // empty lavfi graph (some builds reject lavfi=[]).
      if (filters.isEmpty) return '';
      // PlaybackService merges this into its libmpv audio-filter graph.
      return 'lavfi=[${filters.join(",")}]';
    }

    if (s.studioClarityEnabled) {
      final exciterTrim = s.clarityPreset.trimsDb.length > 7
          ? s.clarityPreset.trimsDb[7]
          : 0.0;
      final intensity = (1.3 + exciterTrim * 0.15).clamp(0.6, 2.0);
      filters.add('crystalizer=i=${intensity.toStringAsFixed(2)}:c=1');
    }
    filters.add('alimiter=limit=0.98:level=0');
    return 'format=floatp,lavfi=[${filters.join(",")}]';
  }

  /// Parametric peaking graph. The bundled iOS libmpv only ships the
  /// `equalizer` lavfi filter, so bands are `t=q` peaking curves with
  /// variable frequency and Q; shelves and passes would reject the graph.
  ///
  /// Headroom mirrors the 10-band path (uniform shift of maxBoost) with the
  /// user preamp floor added on top: the loudest band lands at
  /// [EqualizerState.parametricPreampDb] (<= 0 dB), so positive boosts can
  /// never clip and no limiter filter is needed.
  static String _formatParametric(EqualizerState s) {
    final active = s.parametricBands
        .where((b) => b.enabled && b.gainDb.abs() >= 0.05)
        .toList();
    if (active.isEmpty) return '';

    var maxBoost = 0.0;
    for (final b in active) {
      if (b.gainDb > maxBoost) maxBoost = b.gainDb;
    }
    final shift = (maxBoost - s.parametricPreampDb)
        .clamp(0.0, maxBoost - peqMinPreampDb);

    final filters = <String>[];
    for (final b in active) {
      final gain = b.gainDb - shift;
      if (gain.abs() < 0.05) continue;
      filters.add(b.toMpvFilter(gain));
    }
    if (filters.isEmpty) return '';
    // PlaybackService merges this into its libmpv audio-filter graph.
    return 'lavfi=[${filters.join(",")}]';
  }
}
