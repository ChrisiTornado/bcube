import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_envelope.dart';
import '../../../core/network/api_providers.dart';

/// `white`, `color` or `scene`: the strip shows one at a time, the others keep their values.
enum LightMode { white, color, scene }

/// Placeholder scenes (ours, not Govee's), the same as on the web.
enum LightScene { sunset, ocean, forest, campfire }

/// The light profile of a user (user-service `/api/users/me/light-profile`), the same in web and app.
@immutable
class LightProfile {
  const LightProfile({
    required this.brightness,
    required this.mode,
    required this.colorTem,
    required this.color,
    required this.scene,
  });

  static const fallback = LightProfile(
    brightness: 70,
    mode: LightMode.white,
    colorTem: 4000,
    color: Color(0xFFFF8728),
    scene: LightScene.sunset,
  );

  /// 0-100; 0 switches the strip off.
  final int brightness;
  final LightMode mode;

  /// Kelvin, white mode.
  final int colorTem;

  /// Colour mode.
  final Color color;
  final LightScene scene;

  bool get isOff => brightness == 0;

  factory LightProfile.fromJson(Map<String, dynamic> json) {
    final rgb = json['color'] is Map ? Map<String, dynamic>.from(json['color'] as Map) : const <String, dynamic>{};
    int channel(String key, int fallback) => (rgb[key] as num?)?.toInt() ?? fallback;
    return LightProfile(
      brightness: (json['brightness'] as num?)?.toInt() ?? fallback.brightness,
      mode: LightMode.values.asNameMap()[json['mode']] ?? LightMode.white,
      colorTem: (json['colorTem'] as num?)?.toInt() ?? fallback.colorTem,
      color: Color.fromARGB(255, channel('r', 255), channel('g', 135), channel('b', 40)),
      scene: LightScene.values.asNameMap()[json['scene']] ?? LightScene.sunset,
    );
  }

  Map<String, Object?> toJson() => {
    'brightness': brightness,
    'mode': mode.name,
    'colorTem': colorTem,
    'color': {'r': _channel(color.r), 'g': _channel(color.g), 'b': _channel(color.b)},
    'scene': scene.name,
  };

  LightProfile copyWith({int? brightness, LightMode? mode, int? colorTem, Color? color, LightScene? scene}) =>
      LightProfile(
        brightness: brightness ?? this.brightness,
        mode: mode ?? this.mode,
        colorTem: colorTem ?? this.colorTem,
        color: color ?? this.color,
        scene: scene ?? this.scene,
      );

  @override
  bool operator ==(Object other) =>
      other is LightProfile &&
      other.brightness == brightness &&
      other.mode == mode &&
      other.colorTem == colorTem &&
      other.color.toARGB32() == color.toARGB32() &&
      other.scene == scene;

  @override
  int get hashCode => Object.hash(brightness, mode, colorTem, color.toARGB32(), scene);
}

int _channel(double value) => (value * 255).round().clamp(0, 255);

/// The strip's ranges and the defaults, from user-service (`/api/users/light-rules`).
@immutable
class LightRules {
  const LightRules({
    required this.brightnessMin,
    required this.brightnessMax,
    required this.colorTemMin,
    required this.colorTemMax,
    required this.defaults,
  });

  static const fallback = LightRules(
    brightnessMin: 0,
    brightnessMax: 100,
    colorTemMin: 2000,
    colorTemMax: 9000,
    defaults: LightProfile.fallback,
  );

  final int brightnessMin;
  final int brightnessMax;
  final int colorTemMin;
  final int colorTemMax;
  final LightProfile defaults;

  factory LightRules.fromJson(Map<String, dynamic> json) => LightRules(
    brightnessMin: (json['brightnessMin'] as num?)?.toInt() ?? fallback.brightnessMin,
    brightnessMax: (json['brightnessMax'] as num?)?.toInt() ?? fallback.brightnessMax,
    colorTemMin: (json['colorTemMin'] as num?)?.toInt() ?? fallback.colorTemMin,
    colorTemMax: (json['colorTemMax'] as num?)?.toInt() ?? fallback.colorTemMax,
    defaults: json['defaults'] is Map
        ? LightProfile.fromJson(Map<String, dynamic>.from(json['defaults'] as Map))
        : LightProfile.fallback,
  );
}

class LightProfileRepository {
  LightProfileRepository(this._api);

  final ApiClient _api;

  Future<LightRules> rules() async {
    final envelope = await _api.get(
      '/api/users/light-rules',
      authenticated: false,
      decode: (data) => LightRules.fromJson(asJsonMap(data)),
    );
    return envelope.data;
  }

  Future<LightProfile> load() async {
    final envelope = await _api.get(
      '/api/users/me/light-profile',
      decode: (data) => LightProfile.fromJson(Map<String, dynamic>.from(asJsonMap(data)['profile'] as Map)),
    );
    return envelope.data;
  }

  Future<LightProfile> save(LightProfile profile) async {
    final envelope = await _api.put(
      '/api/users/me/light-profile',
      body: profile.toJson(),
      decode: (data) => LightProfile.fromJson(Map<String, dynamic>.from(asJsonMap(data)['profile'] as Map)),
    );
    return envelope.data;
  }
}

final lightProfileRepositoryProvider = Provider<LightProfileRepository>(
  (ref) => LightProfileRepository(ref.watch(apiClientProvider)),
);

/// The colour swatches of colour mode (same as the web).
const lightSwatches = <Color>[
  Color(0xFFFF281E),
  Color(0xFFFF8728),
  Color(0xFFFFF03C),
  Color(0xFF50FF46),
  Color(0xFF0014FF),
  Color(0xFF64FAFF),
  Color(0xFF8719F5),
  Color(0xFFFFFFFF),
];

/// The colours a scene cycles through in the preview.
const sceneColors = <LightScene, List<Color>>{
  LightScene.sunset: [Color(0xFFFF5E28), Color(0xFFFF2D6E), Color(0xFF9628C8)],
  LightScene.ocean: [Color(0xFF005AFF), Color(0xFF00C8DC), Color(0xFF1E28C8)],
  LightScene.forest: [Color(0xFF28BE46), Color(0xFF96DC32), Color(0xFF00825A)],
  LightScene.campfire: [Color(0xFFFF6E00), Color(0xFFFF3C00), Color(0xFFFFA014)],
};

/// Approximate colour of white light at [kelvin] (Tanner Helland's fit, as on the web).
Color kelvinToColor(int kelvin) {
  final t = kelvin / 100;
  double clamp(double v) => v.clamp(0, 255).toDouble();
  final r = t <= 66 ? 255.0 : clamp(329.698727446 * math.pow(t - 60, -0.1332047592));
  final g = t <= 66
      ? clamp(99.4708025861 * math.log(t) - 161.1195681661)
      : clamp(288.1221695283 * math.pow(t - 60, -0.0755148492));
  final b = t >= 66 ? 255.0 : (t <= 19 ? 0.0 : clamp(138.5177312231 * math.log(t - 10) - 305.0447927307));
  return Color.fromARGB(255, r.round(), g.round(), b.round());
}
