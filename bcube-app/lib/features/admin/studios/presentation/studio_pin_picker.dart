import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../map/application/map_providers.dart';

/// A small map with the studio's pin: tapping the map moves the pin there. Without a [pin] the
/// map shows Vienna and no marker.
class StudioPinPicker extends ConsumerWidget {
  const StudioPinPicker({super.key, required this.pin, required this.onChanged});

  final LatLng? pin;
  final ValueChanged<LatLng> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pin = this.pin;
    return ClipRRect(
      borderRadius: BorderRadius.circular(BcubeRadius.md),
      child: SizedBox(
        height: 220,
        child: FlutterMap(
          options: MapOptions(
            initialCenter: pin ?? viennaCenter,
            initialZoom: pin == null ? 12 : 16,
            minZoom: 4,
            maxZoom: 19,
            backgroundColor: BcubeColors.backgroundMiddle,
            interactionOptions: const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
            onTap: (_, point) => onChanged(point),
          ),
          children: [
            ref.watch(mapTileLayerProvider),
            if (pin != null)
              MarkerLayer(
                markers: [
                  Marker(
                    point: pin,
                    width: 40,
                    height: 40,
                    alignment: Alignment.topCenter,
                    child: const Icon(Icons.location_on_rounded, color: BcubeColors.accent, size: 40),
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
      ),
    );
  }
}
