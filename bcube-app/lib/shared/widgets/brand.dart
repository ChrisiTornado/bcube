import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// The bcube logo tile (iOS `BrandLogoMark`).
class BrandLogoMark extends StatelessWidget {
  const BrandLogoMark({super.key, this.size = 62, this.cornerRadius = 18, this.showsShadow = true});

  final double size;
  final double cornerRadius;
  final bool showsShadow;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(cornerRadius);
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(color: BcubeColors.panelStroke),
          boxShadow: showsShadow
              ? [
                  BoxShadow(
                    color: BcubeColors.accent.withValues(alpha: 0.2),
                    blurRadius: 16,
                    offset: const Offset(0, 10),
                  ),
                ]
              : null,
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: Image.asset('assets/images/brand_logo.jpg', fit: BoxFit.cover, filterQuality: FilterQuality.high),
        ),
      ),
    );
  }
}

/// Logo + "cube" word mark on a dark pill (iOS `BrandBadgeView`), used on the auth screens.
class BrandBadge extends StatelessWidget {
  const BrandBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'bcube',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: BcubeColors.panelStrong.withValues(alpha: 0.78 * 0.82),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: BcubeColors.panelStroke),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          // A logo: the same size at every system text size.
          child: MediaQuery.withNoTextScaling(
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                BrandLogoMark(),
                SizedBox(width: 14),
                ExcludeSemantics(
                  child: Text(
                    'cube',
                    style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: BcubeColors.textPrimary),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
