import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/env.dart';
import '../../../core/models/studio.dart';
import '../../../core/studios/studio_repository.dart';

/// Where the map starts and what it falls back to: Vienna, as on the web and iOS.
const viennaCenter = LatLng(48.2082, 16.3738);

/// The studios the map can place: those with coordinates.
final mapStudiosProvider = FutureProvider<List<Studio>>((ref) async {
  final studios = await ref.watch(studioRepositoryProvider).getAllStudios();
  return [
    for (final studio in studios)
      if (studio.hasCoordinates) studio,
  ];
});

/// The map's base layer: the web's Mapbox style (raster tiles) with its public token, or
/// OpenStreetMap when no token is configured. Overridden in widget tests (no network).
final mapTileLayerProvider = Provider<Widget>((ref) {
  const token = Env.mapboxToken;
  if (token.isNotEmpty) {
    return TileLayer(
      urlTemplate: 'https://api.mapbox.com/styles/v1/mapbox/streets-v12/tiles/256/{z}/{x}/{y}@2x?access_token={token}',
      additionalOptions: const {'token': token},
      userAgentPackageName: 'at.bcube.app',
      maxNativeZoom: 20,
    );
  }
  return TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'at.bcube.app');
});

/// Attribution the tile provider requires.
final mapAttributionProvider = Provider<List<String>>(
  (ref) => Env.mapboxToken.isNotEmpty ? const ['© Mapbox', '© OpenStreetMap'] : const ['© OpenStreetMap'],
);
