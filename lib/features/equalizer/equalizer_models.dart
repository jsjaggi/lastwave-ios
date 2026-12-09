/// 10-band Equalizer models and presets ported from LastWave-Native.
///
/// Center frequencies map directly to the ISO octave bands. Gain range is
/// ±8 dB to guarantee clean, unclipped, audiophile-grade output.
library;

import 'dart:convert';
import 'dart:math' as math;

const List<int> eqBandFreqsHz = [
  31,
  63,
  125,
  250,
  500,
  1000,
  2000,
  4000,
  8000,
  16000,
];

const double eqMaxGainDb = 8.0;

/// Compact frequency label under each band slider ("31", "125", "1k", "16k"...).
String eqBandLabel(int hz) => hz >= 1000 ? '${hz ~/ 1000}k' : '$hz';

class EqPreset {
  final String name;
  final List<double> gainsDb;

  const EqPreset(this.name, this.gainsDb);
}

/// Listening-tested curves from LastWave-Native.
class EqualizerPresets {
  EqualizerPresets._();

  static const String customName = 'Custom';

  static const flat = EqPreset(
    'Default',
    [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
  );

  /// Crystal-open audiophile reference curve for Studio Master Clarity.
  /// Tight, controlled sub-bass depth, deliberate low-mid dip that removes
  /// congestion, natural vocal body, presence lift and a silky air shelf.
  static const studioMaster = EqPreset(
    'Studio Master',
    [2.7, 2.2, 0.6, -2.6, -0.6, 1.2, 3.0, 4.0, 4.3, 4.8],
  );

  static const vocalClarity = EqPreset(
    'Vocal Clarity',
    [-1.2, -0.5, 0.0, 1.0, 2.5, 3.5, 2.8, 2.0, 1.5, 1.0],
  );

  static const deepBassClean = EqPreset(
    'Deep Bass Clean',
    [4.8, 3.5, 2.5, 0.0, -0.5, 0.0, 0.0, 0.0, 0.5, 0.5],
  );

  static const rock = EqPreset(
    'Rock',
    [3.8, 3.0, 1.5, -1.0, -0.8, 0.5, 2.0, 3.0, 3.8, 4.0],
  );

  static const pop = EqPreset(
    'Pop',
    [-0.8, 0.0, 1.0, 2.0, 1.8, 1.0, 0.5, 1.0, 1.8, 2.5],
  );

  static const electronic = EqPreset(
    'Electronic',
    [4.2, 3.0, 2.0, -0.5, 0.5, 2.0, 2.5, 2.5, 3.2, 4.0],
  );

  static const rnb = EqPreset(
    'R&B',
    [4.8, 3.5, 2.0, -0.5, -0.8, 0.5, 1.8, 2.5, 3.0, 3.0],
  );

  static const acoustic = EqPreset(
    'Acoustic',
    [2.8, 2.0, 1.5, 1.0, 1.8, 2.0, 1.2, 1.0, 1.2, 1.5],
  );

  static const classical = EqPreset(
    'Classical',
    [2.8, 2.0, 1.5, 0.0, 0.0, 0.5, 1.8, 2.0, 2.8, 3.0],
  );

  static const jazz = EqPreset(
    'Jazz',
    [2.2, 1.5, 1.0, -0.5, 0.2, 1.0, 1.8, 2.0, 2.5, 2.5],
  );

  static const trebleAir = EqPreset(
    'Treble Air',
    [0.0, 0.0, -0.5, -0.5, 0.2, 1.0, 1.8, 3.0, 4.0, 5.0],
  );

  static const bassBoost = EqPreset(
    'Bass Boost',
    [6.0, 5.0, 3.5, 1.5, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
  );

  static const warm = EqPreset(
    'Warm',
    [2.0, 2.0, 1.5, 1.0, 0.5, 0.0, -0.5, -1.2, -2.0, -2.8],
  );

  static const bright = EqPreset(
    'Bright',
    [-1.0, -0.5, 0.0, 0.0, 0.0, 0.5, 1.5, 3.0, 4.0, 4.5],
  );

  static const lateNight = EqPreset(
    'Late Night',
    [1.5, 1.0, 0.5, 0.0, 0.0, 0.5, 1.0, 1.0, 0.5, 0.0],
  );

  static const speech = EqPreset(
    'Speech / Podcast',
    [-4.0, -3.0, -1.5, 0.0, 1.5, 3.0, 3.5, 2.5, 0.5, -1.0],
  );

  static const List<EqPreset> all = [
    flat,
    studioMaster,
    vocalClarity,
    deepBassClean,
    bassBoost,
    warm,
    bright,
    lateNight,
    rock,
    pop,
    electronic,
    rnb,
    acoustic,
    classical,
    jazz,
    trebleAir,
    speech,
  ];

  static EqPreset? byName(String name) {
    for (final preset in all) {
      if (preset.name.toLowerCase() == name.toLowerCase()) {
        return preset;
      }
    }
    return null;
  }
}

/// Output preset descriptor for the native Studio Master Clarity chain.
class ClarityPreset {
  final int index;
  final String key;
  final String displayName;
  final String description;
  final List<double> trimsDb;

  const ClarityPreset({
    required this.index,
    required this.key,
    required this.displayName,
    required this.description,
    required this.trimsDb,
  });
}

class ClarityPresets {
  ClarityPresets._();

  static const reference = ClarityPreset(
    index: 0,
    key: 'reference',
    displayName: 'Reference',
    description: 'Unmodified audiophile reference curve; all stage trims 0 dB.',
    trimsDb: [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
  );

  static const speaker = ClarityPreset(
    index: 1,
    key: 'speaker',
    displayName: 'Speaker',
    description: 'Reduced sub-bass (-1.5 dB) and gentler air (-0.5 dB) for small desktop drivers.',
    trimsDb: [0.0, -1.5, 0.0, 0.0, 0.0, -0.5, 0.0, 0.0],
  );

  static const headphone = ClarityPreset(
    index: 2,
    key: 'headphone',
    displayName: 'Headphone',
    description: 'Lighter bass (-0.5 dB) and softer presence (-1.0 dB) for close-coupled drivers.',
    trimsDb: [0.0, -0.5, 0.0, 0.0, -1.0, 0.0, 0.0, 0.0],
  );

  static const dac = ClarityPreset(
    index: 3,
    key: 'dac',
    displayName: 'DAC',
    description: 'Gentler air (-1.5 dB shelf, -1.0 dB exciter) for revealing external DAC chains.',
    trimsDb: [0.0, 0.0, 0.0, 0.0, 0.0, -1.5, 0.0, -1.0],
  );

  static const List<ClarityPreset> all = [
    reference,
    speaker,
    headphone,
    dac,
  ];

  static ClarityPreset byKey(String key) {
    for (final p in all) {
      if (p.key.toLowerCase() == key.toLowerCase()) return p;
    }
    return reference;
  }
}

class EqualizerState {
  final bool enabled;
  final String presetName;
  final List<double> gainsDb;
  final bool studioClarityEnabled;
  final String clarityPresetKey;

  /// '10band' (ISO octave faders) or 'parametric' (peaking bands with
  /// frequency/gain/Q control).
  final String mode;
  final List<ParametricBand> parametricBands;
  final String parametricPresetName;

  /// Headroom-only preamp floor for the parametric graph (dB, <= 0).
  final double parametricPreampDb;

  static const String mode10Band = '10band';
  static const String modeParametric = 'parametric';

  const EqualizerState({
    this.enabled = false,
    this.presetName = 'Default',
    this.gainsDb = const [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
    this.studioClarityEnabled = false,
    this.clarityPresetKey = 'reference',
    this.mode = mode10Band,
    this.parametricBands = const [],
    this.parametricPresetName = 'Default',
    this.parametricPreampDb = 0.0,
  });

  bool get isParametric => mode == modeParametric;

  EqualizerState copyWith({
    bool? enabled,
    String? presetName,
    List<double>? gainsDb,
    bool? studioClarityEnabled,
    String? clarityPresetKey,
    String? mode,
    List<ParametricBand>? parametricBands,
    String? parametricPresetName,
    double? parametricPreampDb,
  }) {
    return EqualizerState(
      enabled: enabled ?? this.enabled,
      presetName: presetName ?? this.presetName,
      gainsDb: gainsDb ?? this.gainsDb,
      studioClarityEnabled: studioClarityEnabled ?? this.studioClarityEnabled,
      clarityPresetKey: clarityPresetKey ?? this.clarityPresetKey,
      mode: mode ?? this.mode,
      parametricBands: parametricBands ?? this.parametricBands,
      parametricPresetName: parametricPresetName ?? this.parametricPresetName,
      parametricPreampDb: parametricPreampDb ?? this.parametricPreampDb,
    );
  }

  /// Active ClarityPreset descriptor.
  ClarityPreset get clarityPreset => ClarityPresets.byKey(clarityPresetKey);

  /// Combined curve with Studio Master Clarity trims factored in.
  List<double> get combinedGainsDb {
    return List.generate(eqBandFreqsHz.length, (i) {
      double gain = enabled ? gainsDb[i] : 0.0;
      if (studioClarityEnabled) {
        final clarity = ClarityPresets.byKey(clarityPresetKey);
        final smGain = EqualizerPresets.studioMaster.gainsDb[i];
        double trim = 0.0;
        if (i == 1) {
          trim = clarity.trimsDb[1]; // 63Hz
        } else if (i == 3) {
          trim = clarity.trimsDb[2]; // 250Hz
        } else if (i == 4) {
          trim = clarity.trimsDb[3]; // 500Hz
        } else if (i == 6 || i == 7) {
          trim = clarity.trimsDb[4]; // 2k-4k presence
        } else if (i >= 8) {
          trim = clarity.trimsDb[5]; // 8k-16k air
          // The "exciter" stage trims the very top band too (DAC target).
          if (i == 9) trim += clarity.trimsDb[7];
        }
        gain += (smGain + trim);
      }
      return gain.clamp(-eqMaxGainDb, eqMaxGainDb);
    });
  }

  /// Whether any audio filtering is active (EQ enabled or Studio Clarity active).
  bool get isProcessingActive => enabled || studioClarityEnabled;
}

// ---------------------------------------------------------------------------
// Parametric EQ
//
// The bundled iOS libmpv compiles FFmpeg with only the `equalizer` lavfi
// filter (media-kit libmpv-darwin-build `--disable-all` plus
// `--enable-filter=equalizer`), so parametric bands are peaking-only with
// variable frequency, gain, and Q. Shelf and pass filters would reject the
// whole graph, and one unavailable filter takes the track's audio down with
// it, so they are deliberately not offered.
// ---------------------------------------------------------------------------

/// Peaking-band parameter ranges (Android PEQ parity, minus shelf types).
const double peqMaxGainDb = 12.0;
const double peqMinQ = 0.1;
const double peqMaxQ = 10.0;
const double peqDefaultQ = 0.707;
const int peqMinFreqHz = 20;
const int peqMaxFreqHz = 20000;
const int peqMaxBands = 10;

/// Headroom-only preamp floor in dB. The graph has no limiter filter, so the
/// preamp can only pull the loudest band down, never boost.
const double peqMinPreampDb = -12.0;

class ParametricBand {
  final int freqHz;
  final double gainDb;
  final double q;
  final bool enabled;

  const ParametricBand({
    required this.freqHz,
    required this.gainDb,
    required this.q,
    this.enabled = true,
  });

  ParametricBand copyWith({
    int? freqHz,
    double? gainDb,
    double? q,
    bool? enabled,
  }) {
    return ParametricBand(
      freqHz: freqHz ?? this.freqHz,
      gainDb: gainDb ?? this.gainDb,
      q: q ?? this.q,
      enabled: enabled ?? this.enabled,
    );
  }

  Map<String, dynamic> toJson() => {
        'f': freqHz,
        'g': gainDb,
        'q': q,
        'e': enabled,
      };

  static ParametricBand fromJson(Map<String, dynamic> json) {
    return ParametricBand(
      freqHz: ((json['f'] as num?) ?? 1000)
          .clamp(peqMinFreqHz, peqMaxFreqHz)
          .round(),
      gainDb: ((json['g'] as num?) ?? 0.0).toDouble().clamp(
            -peqMaxGainDb,
            peqMaxGainDb,
          ),
      q: ((json['q'] as num?) ?? peqDefaultQ).toDouble().clamp(peqMinQ, peqMaxQ),
      enabled: (json['e'] as bool?) ?? true,
    );
  }

  /// mpv lavfi peaking band. Gain is applied by the caller after headroom.
  String toMpvFilter(double gainDb) {
    final qStr = q.toStringAsFixed(2);
    final gStr = gainDb.toStringAsFixed(1);
    return 'equalizer=f=$freqHz:t=q:w=$qStr:g=$gStr';
  }
}

class ParametricEqPreset {
  final String name;
  final List<ParametricBand> bands;

  const ParametricEqPreset(this.name, this.bands);
}

/// Listening-tested peaking curves. Every band stays at or below +6 dB so
/// the headroom shift never fully flattens a preset.
class ParametricEqPresets {
  ParametricEqPresets._();

  static const String customName = 'Custom';

  static const flat = ParametricEqPreset('Default', []);

  static const bassLift = ParametricEqPreset('Bass Lift', [
    ParametricBand(freqHz: 60, gainDb: 6.0, q: 0.8),
    ParametricBand(freqHz: 150, gainDb: 3.0, q: 1.0),
  ]);

  static const bassReduce = ParametricEqPreset('Bass Reduce', [
    ParametricBand(freqHz: 90, gainDb: -4.0, q: 1.0),
    ParametricBand(freqHz: 250, gainDb: -2.5, q: 1.3),
  ]);

  static const vocalPresence = ParametricEqPreset('Vocal Presence', [
    ParametricBand(freqHz: 300, gainDb: -2.0, q: 1.2),
    ParametricBand(freqHz: 2500, gainDb: 3.5, q: 1.0),
    ParametricBand(freqHz: 4000, gainDb: 1.5, q: 1.3),
  ]);

  static const warmAnalog = ParametricEqPreset('Warm Analog', [
    ParametricBand(freqHz: 120, gainDb: 3.0, q: 0.9),
    ParametricBand(freqHz: 400, gainDb: -1.5, q: 1.1),
    ParametricBand(freqHz: 9000, gainDb: -2.0, q: 1.0),
  ]);

  static const airSparkle = ParametricEqPreset('Air & Sparkle', [
    ParametricBand(freqHz: 6000, gainDb: 1.5, q: 1.1),
    ParametricBand(freqHz: 12000, gainDb: 4.0, q: 0.9),
  ]);

  static const deMud = ParametricEqPreset('De-Mud', [
    ParametricBand(freqHz: 250, gainDb: -3.5, q: 1.1),
    ParametricBand(freqHz: 500, gainDb: -2.0, q: 1.4),
    ParametricBand(freqHz: 3500, gainDb: 2.0, q: 1.0),
  ]);

  static const loudness = ParametricEqPreset('Loudness', [
    ParametricBand(freqHz: 70, gainDb: 4.0, q: 0.8),
    ParametricBand(freqHz: 2500, gainDb: 2.5, q: 1.1),
    ParametricBand(freqHz: 10000, gainDb: 2.5, q: 1.0),
  ]);

  static const List<ParametricEqPreset> all = [
    flat,
    bassLift,
    bassReduce,
    vocalPresence,
    warmAnalog,
    airSparkle,
    deMud,
    loudness,
  ];

  static ParametricEqPreset? byName(String name) {
    for (final preset in all) {
      if (preset.name.toLowerCase() == name.toLowerCase()) {
        return preset;
      }
    }
    return null;
  }
}

/// Combined peaking response of [bands] in dB at [points] log-spaced
/// positions from 20 Hz to 20 kHz, evaluated with the RBJ cookbook
/// magnitude at a 44.1 kHz reference rate. Used by the response preview.
List<double> peqResponseCurve(List<ParametricBand> bands, {int points = 32}) {
  const fs = 44100.0;
  return List.generate(points, (i) {
    final frac = points <= 1 ? 0.0 : i / (points - 1);
    final f =
        peqMinFreqHz * math.pow(peqMaxFreqHz / peqMinFreqHz, frac).toDouble();
    final w = 2 * math.pi * f / fs;
    final c = math.cos(w);
    final s = math.sin(w);
    final c2 = math.cos(2 * w);
    final s2 = math.sin(2 * w);
    var db = 0.0;
    for (final b in bands) {
      if (!b.enabled || b.gainDb.abs() < 0.05) continue;
      final a = math.pow(10.0, b.gainDb / 40.0).toDouble();
      final alpha = s / (2 * b.q);
      final b0 = 1 + alpha * a;
      final b1 = -2 * c;
      final b2 = 1 - alpha * a;
      final a0 = 1 + alpha / a;
      final a1 = -2 * c;
      final a2 = 1 - alpha / a;
      final nRe = b0 + b1 * c + b2 * c2;
      final nIm = -(b1 * s + b2 * s2);
      final dRe = a0 + a1 * c + a2 * c2;
      final dIm = -(a1 * s + a2 * s2);
      final mag2 = (nRe * nRe + nIm * nIm) / (dRe * dRe + dIm * dIm);
      db += 10 * (math.log(mag2 <= 0 ? 1e-12 : mag2) / math.ln10);
    }
    return db;
  });
}

/// Parses the persisted parametric band list ("[{f,g,q,e},...]"). Returns
/// the stored bands, or null when nothing valid is stored.
List<ParametricBand>? parseParametricBands(String raw) {
  if (raw.isEmpty) return null;
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! List) return null;
    final bands = <ParametricBand>[];
    for (final item in decoded) {
      if (item is Map<String, dynamic>) {
        bands.add(ParametricBand.fromJson(item));
      } else if (item is Map) {
        bands.add(ParametricBand.fromJson(item.cast<String, dynamic>()));
      }
    }
    if (bands.isEmpty) return null;
    return bands.take(peqMaxBands).toList();
  } catch (_) {
    return null;
  }
}
