import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// Frosted panel with the thin accent stroke (iOS `BcubeCard`).
class BcubeCard extends StatelessWidget {
  const BcubeCard({super.key, required this.child, this.padding = const EdgeInsets.all(BcubeSpacing.md)});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(BcubeRadius.lg);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: const [BoxShadow(color: Color(0x38000000), blurRadius: 24, offset: Offset(0, 18))],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          // Material (not DecoratedBox) so ListTiles and ink splashes inside a card render.
          child: Material(
            color: BcubeColors.panel,
            shape: RoundedRectangleBorder(
              borderRadius: radius,
              side: const BorderSide(color: BcubeColors.panelStroke),
            ),
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}
