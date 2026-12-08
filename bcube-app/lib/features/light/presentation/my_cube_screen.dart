import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_messenger.dart';
import '../../../app/theme.dart';
import '../../../core/network/api_error_text.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/bcube_card.dart';
import '../../../shared/widgets/buttons.dart';
import '../../../shared/widgets/screens.dart';
import '../data/light_profile.dart';

/// "Mein Cube" (web: /my-cube): brightness and colour of the cube's LED strip, saved in the
/// account (user-service) and later applied when the musician walks in. Ranges from the server.
class MyCubeScreen extends ConsumerStatefulWidget {
  const MyCubeScreen({super.key});

  @override
  ConsumerState<MyCubeScreen> createState() => _MyCubeScreenState();
}

class _MyCubeScreenState extends ConsumerState<MyCubeScreen> {
  LightRules _rules = LightRules.fallback;
  LightProfile _profile = LightProfile.fallback;
  LightProfile _saved = LightProfile.fallback;
  bool _loading = true;
  bool _saving = false;
  int _step = 0;
  Timer? _sceneTimer;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
    _sceneTimer = Timer.periodic(const Duration(milliseconds: 2500), (_) {
      if (mounted && _profile.mode == LightMode.scene && !_profile.isOff) setState(() => _step++);
    });
  }

  @override
  void dispose() {
    _sceneTimer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final repo = ref.read(lightProfileRepositoryProvider);
    try {
      final rules = await repo.rules();
      if (mounted) setState(() => _rules = rules);
    } on Exception {
      // The built-in ranges stay.
    }
    try {
      final profile = await repo.load();
      if (mounted) setState(() => _profile = _saved = profile);
    } on Exception catch (error) {
      if (mounted) showAppMessage(ref, error.describe(AppLocalizations.of(context)));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _saving = true);
    try {
      final stored = await ref.read(lightProfileRepositoryProvider).save(_profile);
      if (!mounted) return;
      setState(() => _profile = _saved = stored);
      showAppMessage(ref, l10n.myCubeSaved);
    } on Exception catch (error) {
      showAppMessage(ref, error.describe(l10n));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _update(LightProfile profile) => setState(() => _profile = profile);

  Color get _lightColor => switch (_profile.mode) {
    LightMode.white => kelvinToColor(_profile.colorTem),
    LightMode.color => _profile.color,
    LightMode.scene => sceneColors[_profile.scene]![_step % sceneColors[_profile.scene]!.length],
  };

  String _sceneName(AppLocalizations l10n, LightScene scene) => switch (scene) {
    LightScene.sunset => l10n.myCubeSceneSunset,
    LightScene.ocean => l10n.myCubeSceneOcean,
    LightScene.forest => l10n.myCubeSceneForest,
    LightScene.campfire => l10n.myCubeSceneCampfire,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final level = _profile.isOff ? 0.0 : 0.2 + 0.8 * (_profile.brightness / 100);
    final dirty = _profile != _saved;
    return DetailPage(
      title: l10n.myCubeTitle,
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(BcubeSpacing.md, BcubeSpacing.xs, BcubeSpacing.md, BcubeSpacing.xl),
              children: [
                Semantics(
                  label: l10n.myCubePreview,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 900),
                    height: 160,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(BcubeRadius.md),
                      color: Colors.black,
                      gradient: RadialGradient(
                        center: Alignment.topCenter,
                        radius: 1.3,
                        colors: [
                          _lightColor.withValues(alpha: level),
                          Colors.black,
                        ],
                      ),
                    ),
                    alignment: Alignment.bottomLeft,
                    padding: const EdgeInsets.all(BcubeSpacing.md),
                    child: Text(
                      _profile.isOff ? l10n.myCubeOff : l10n.myCubeBrightness(_profile.brightness),
                      style: BcubeTextStyles.body,
                    ),
                  ),
                ),
                const SizedBox(height: BcubeSpacing.sm),
                Text(l10n.myCubeNote, style: BcubeTextStyles.caption),
                const SizedBox(height: BcubeSpacing.md),
                BcubeCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(l10n.myCubeBrightness(_profile.brightness), style: BcubeTextStyles.body),
                      Slider(
                        value: _profile.brightness.toDouble().clamp(
                          _rules.brightnessMin.toDouble(),
                          _rules.brightnessMax.toDouble(),
                        ),
                        min: _rules.brightnessMin.toDouble(),
                        max: _rules.brightnessMax.toDouble(),
                        label: '${_profile.brightness} %',
                        onChanged: (v) => _update(_profile.copyWith(brightness: v.round())),
                      ),
                      const SizedBox(height: BcubeSpacing.sm),
                      SegmentedButton<LightMode>(
                        segments: [
                          ButtonSegment(
                            value: LightMode.white,
                            label: Text(l10n.myCubeModeWhite),
                            icon: const Icon(Icons.wb_sunny_rounded),
                          ),
                          ButtonSegment(
                            value: LightMode.color,
                            label: Text(l10n.myCubeModeColor),
                            icon: const Icon(Icons.palette_rounded),
                          ),
                          ButtonSegment(
                            value: LightMode.scene,
                            label: Text(l10n.myCubeModeScene),
                            icon: const Icon(Icons.auto_awesome_rounded),
                          ),
                        ],
                        selected: {_profile.mode},
                        onSelectionChanged: (s) => _update(_profile.copyWith(mode: s.first)),
                      ),
                      const SizedBox(height: BcubeSpacing.md),
                      ...switch (_profile.mode) {
                        LightMode.white => [
                          Text(l10n.myCubeColorTem(_profile.colorTem), style: BcubeTextStyles.body),
                          Slider(
                            value: _profile.colorTem.toDouble().clamp(
                              _rules.colorTemMin.toDouble(),
                              _rules.colorTemMax.toDouble(),
                            ),
                            min: _rules.colorTemMin.toDouble(),
                            max: _rules.colorTemMax.toDouble(),
                            divisions: (_rules.colorTemMax - _rules.colorTemMin) ~/ 100,
                            label: '${_profile.colorTem} K',
                            onChanged: (v) => _update(_profile.copyWith(colorTem: v.round())),
                          ),
                        ],
                        LightMode.color => [
                          Wrap(
                            spacing: BcubeSpacing.sm,
                            runSpacing: BcubeSpacing.sm,
                            children: [
                              for (final swatch in lightSwatches)
                                _Swatch(
                                  color: swatch,
                                  selected: swatch.toARGB32() == _profile.color.toARGB32(),
                                  onTap: () => _update(_profile.copyWith(color: swatch)),
                                ),
                            ],
                          ),
                        ],
                        LightMode.scene => [
                          Wrap(
                            spacing: BcubeSpacing.sm,
                            runSpacing: BcubeSpacing.sm,
                            children: [
                              for (final scene in LightScene.values)
                                ChoiceChip(
                                  label: Text(_sceneName(l10n, scene)),
                                  selected: _profile.scene == scene,
                                  onSelected: (_) => _update(_profile.copyWith(scene: scene)),
                                ),
                            ],
                          ),
                        ],
                      },
                    ],
                  ),
                ),
                const SizedBox(height: BcubeSpacing.lg),
                BcubePrimaryButton(
                  label: l10n.myCubeSave,
                  loading: _saving,
                  onPressed: dirty && !_saving ? _save : null,
                ),
              ],
            ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({required this.color, required this.selected, required this.onTap});

  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: selected ? BcubeColors.accent : Colors.white24, width: selected ? 3 : 1),
        ),
      ),
    ),
  );
}
