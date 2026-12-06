import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../core/models/studio.dart';
import '../../../core/network/api_error_text.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/screens.dart';
import '../../../shared/widgets/states.dart';
import '../application/map_providers.dart';
import 'widgets/map_studio_card.dart';

const _overviewZoom = 11.0;
const _studioZoom = 14.5;

/// "Karte" tab: every cube as a marker, with a carousel of cubes at the bottom. Swiping the
/// carousel flies to that cube, tapping a marker selects its card, tapping a card opens the
/// cube in the Cubes tab (iOS: StudiosMapView, web: studio map).
class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> with SingleTickerProviderStateMixin {
  final _map = MapController();
  final _pages = PageController(viewportFraction: 0.88);
  late final _flight = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
  VoidCallback? _flightListener;
  bool _mapReady = false;
  int _selected = 0;

  @override
  void dispose() {
    _flight.dispose();
    _pages.dispose();
    _map.dispose();
    super.dispose();
  }

  LatLng _point(Studio studio) => LatLng(studio.latitude!, studio.longitude!);

  /// Moves the camera to [target], zooming out a little on the way for longer jumps.
  void _flyTo(LatLng target, double zoom) {
    if (!_mapReady) return;
    final from = _map.camera;
    final distance = const Distance().as(LengthUnit.Kilometer, from.center, target);
    final dip = distance > 2 ? 1.5 : 0.0;
    final latTween = Tween(begin: from.center.latitude, end: target.latitude);
    final lngTween = Tween(begin: from.center.longitude, end: target.longitude);
    final zoomTween = TweenSequence([
      TweenSequenceItem(
        tween: Tween(begin: from.zoom, end: zoom - dip),
        weight: 1,
      ),
      TweenSequenceItem(
        tween: Tween(begin: zoom - dip, end: zoom),
        weight: 1,
      ),
    ]);
    final curve = CurvedAnimation(parent: _flight, curve: Curves.easeInOutCubic);
    if (_flightListener != null) _flight.removeListener(_flightListener!);
    _flightListener = () =>
        _map.move(LatLng(latTween.evaluate(curve), lngTween.evaluate(curve)), zoomTween.evaluate(curve));
    _flight
      ..addListener(_flightListener!)
      ..forward(from: 0);
  }

  void _onPageChanged(List<Studio> studios, int index) {
    setState(() => _selected = index);
    _flyTo(_point(studios[index]), _studioZoom);
  }

  void _onMarkerTap(List<Studio> studios, int index) {
    if (index == _selected) {
      _flyTo(_point(studios[index]), _studioZoom);
      return;
    }
    _pages.animateToPage(index, duration: const Duration(milliseconds: 350), curve: Curves.easeOut);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final value = ref.watch(mapStudiosProvider);
    final studios = value.value ?? const <Studio>[];
    final selected = studios.isEmpty ? 0 : _selected.clamp(0, studios.length - 1);

    ref.listen(mapStudiosProvider, (_, next) {
      final loaded = next.value;
      if (loaded == null || loaded.isEmpty) return;
      _selected = 0;
      if (_mapReady) _map.move(_point(loaded.first), _studioZoom);
    });

    return TabPage(
      title: l10n.tabMap,
      child: Stack(
        children: [
          FlutterMap(
            mapController: _map,
            options: MapOptions(
              initialCenter: studios.isEmpty ? viennaCenter : _point(studios[selected]),
              initialZoom: studios.isEmpty ? _overviewZoom : _studioZoom,
              minZoom: 4,
              maxZoom: 19,
              backgroundColor: BcubeColors.backgroundMiddle,
              interactionOptions: const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
              onMapReady: () => _mapReady = true,
            ),
            children: [
              ref.watch(mapTileLayerProvider),
              MarkerLayer(
                markers: [
                  for (var i = 0; i < studios.length; i++)
                    Marker(
                      point: _point(studios[i]),
                      width: 48,
                      height: 48,
                      child: StudioMarker(
                        key: ValueKey('map-marker-${studios[i].id}'),
                        name: studios[i].name,
                        selected: i == selected,
                        onTap: () => _onMarkerTap(studios, i),
                      ),
                    ),
                ],
              ),
              SimpleAttributionLayer.singleLink(
                text: ref.watch(mapAttributionProvider).join(' · '),
                alignment: Alignment.topRight,
                backgroundColor: Colors.white.withValues(alpha: 0.7),
              ),
            ],
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: BcubeSpacing.md,
            child: switch (value) {
              AsyncValue(isLoading: true, hasValue: false) => _Overlay(
                child: BcubeLoadingView(message: l10n.mapLoading),
              ),
              AsyncValue(:final error?, hasValue: false) => _Overlay(
                child: EmptyStateCard(
                  title: l10n.mapErrorTitle,
                  message: error is Exception ? error.describe(l10n) : l10n.mapErrorTitle,
                  actionLabel: l10n.retry,
                  onAction: () => ref.invalidate(mapStudiosProvider),
                ),
              ),
              _ when studios.isEmpty => _Overlay(
                child: EmptyStateCard(title: l10n.mapEmptyTitle, message: l10n.mapEmptyMessage),
              ),
              _ => SizedBox(
                height: 118,
                child: PageView.builder(
                  controller: _pages,
                  itemCount: studios.length,
                  onPageChanged: (index) => _onPageChanged(studios, index),
                  itemBuilder: (context, index) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: BcubeSpacing.xs),
                    child: MapStudioCard(
                      studio: studios[index],
                      onTap: () => context.go(AppRoutes.studioDetail(studios[index].id)),
                    ),
                  ),
                ),
              ),
            },
          ),
        ],
      ),
    );
  }
}

class _Overlay extends StatelessWidget {
  const _Overlay({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: BcubeSpacing.md),
    child: child,
  );
}

/// A cube on the map; the selected one is larger with a white ring.
class StudioMarker extends StatelessWidget {
  const StudioMarker({super.key, required this.name, required this.selected, required this.onTap});

  final String name;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final size = selected ? 26.0 : 18.0;
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: name,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: BcubeColors.accent,
              shape: BoxShape.circle,
              border: Border.all(color: selected ? Colors.white : Colors.black.withValues(alpha: 0.35), width: 3),
              boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 6, offset: Offset(0, 2))],
            ),
          ),
        ),
      ),
    );
  }
}
