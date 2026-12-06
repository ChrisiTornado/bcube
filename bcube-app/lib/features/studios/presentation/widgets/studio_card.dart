import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../core/models/studio.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/format/formatters.dart';
import '../../../../shared/widgets/bcube_card.dart';
import '../../../../shared/widgets/headers.dart';
import '../../../../shared/widgets/text_scale.dart';
import 'studio_image.dart';

/// A studio in a list: thumbnail, name, address and hourly price.
class StudioCard extends StatelessWidget {
  const StudioCard({super.key, required this.studio, required this.onTap});

  final Studio studio;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final rate = studio.hourlyRateCents;
    final price = rate != null && rate > 0 ? PriceChip(label: l10n.pricePerHour(formatEuro(rate))) : null;
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(studio.name, style: BcubeTextStyles.headline),
        // Only admins get inactive cubes (the public list hides them).
        if (!studio.isActive) ...[
          const SizedBox(height: 4),
          BcubeTag(
            label: l10n.adminStudioInactive,
            icon: Icons.visibility_off_rounded,
            color: BcubeColors.textSecondary,
          ),
        ],
        if (studio.address.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(studio.address, style: BcubeTextStyles.bodySecondary),
        ],
      ],
    );
    return BcubeCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: StudioImage(path: studio.thumbnailUrl),
            ),
            Padding(
              padding: const EdgeInsets.all(BcubeSpacing.md),
              // At large text sizes the price goes below the name: side by side they overflow.
              child: usesLargeText(context)
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        details,
                        if (price != null) ...[const SizedBox(height: BcubeSpacing.xs), price],
                      ],
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: details),
                        if (price != null) ...[const SizedBox(width: BcubeSpacing.sm), price],
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class PriceChip extends StatelessWidget {
  const PriceChip({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: BcubeColors.accent.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: BcubeColors.panelStroke),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      child: Text(label, style: BcubeTextStyles.caption.copyWith(color: BcubeColors.accent)),
    ),
  );
}
