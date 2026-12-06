import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../core/models/studio.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/format/formatters.dart';
import '../../../../shared/widgets/bcube_card.dart';
import '../../../studios/presentation/widgets/studio_card.dart';
import '../../../studios/presentation/widgets/studio_image.dart';

/// A studio in the map's carousel: picture, name, address, price; tap opens it.
class MapStudioCard extends StatelessWidget {
  const MapStudioCard({super.key, required this.studio, required this.onTap});

  final Studio studio;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final rate = studio.hourlyRateCents;
    // The glass card alone washes out over the light map: give it a solid backing.
    return DecoratedBox(
      decoration: BoxDecoration(
        color: BcubeColors.backgroundMiddle,
        borderRadius: BorderRadius.circular(BcubeRadius.lg),
        boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 12, offset: Offset(0, 4))],
      ),
      child: BcubeCard(
        padding: EdgeInsets.zero,
        child: InkWell(
          onTap: onTap,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(width: 110, child: StudioImage(path: studio.thumbnailUrl)),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(BcubeSpacing.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(studio.name, style: BcubeTextStyles.headline, maxLines: 1, overflow: TextOverflow.ellipsis),
                      if (studio.address.isNotEmpty)
                        Text(
                          studio.address,
                          style: BcubeTextStyles.bodySecondary,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      if (rate != null && rate > 0) ...[
                        const SizedBox(height: BcubeSpacing.xs),
                        PriceChip(label: l10n.pricePerHour(formatEuro(rate))),
                      ],
                    ],
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(right: BcubeSpacing.xs),
                child: Icon(Icons.chevron_right_rounded, color: BcubeColors.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
