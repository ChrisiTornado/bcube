import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// Dark diagonal gradient with two soft orange glows (iOS `BcubeBackground`).
class BcubeBackground extends StatelessWidget {
  const BcubeBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [BcubeColors.backgroundTop, BcubeColors.backgroundMiddle, BcubeColors.backgroundBottom],
        ),
      ),
      child: Stack(
        children: [
          const _Glow(alignment: Alignment(-1.1, -0.85), size: 220, opacity: 0.16),
          const _Glow(alignment: Alignment(1.2, 0.95), size: 240, opacity: 0.12),
          Positioned.fill(child: child),
        ],
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.alignment, required this.size, required this.opacity});

  final Alignment alignment;
  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: IgnorePointer(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: BcubeColors.accent.withValues(alpha: opacity),
                blurRadius: 90,
                spreadRadius: size / 4,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
