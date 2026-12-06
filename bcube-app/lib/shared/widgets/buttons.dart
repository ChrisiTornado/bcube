import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// Full-width orange gradient button (iOS `BcubePrimaryButtonStyle`). Shows a spinner and
/// ignores taps while [loading].
class BcubePrimaryButton extends StatelessWidget {
  const BcubePrimaryButton({super.key, required this.label, required this.onPressed, this.loading = false, this.icon});

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    return _PressScale(
      child: Opacity(
        opacity: enabled || loading ? 1 : 0.5,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(BcubeRadius.md),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [BcubeColors.accent, BcubeColors.accentSoft],
            ),
            boxShadow: [
              BoxShadow(color: BcubeColors.accent.withValues(alpha: 0.18), blurRadius: 18, offset: const Offset(0, 12)),
            ],
          ),
          child: _ButtonBody(
            label: label,
            icon: icon,
            loading: loading,
            onPressed: enabled ? onPressed : null,
            foreground: Colors.black.withValues(alpha: 0.92),
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

/// Full-width outlined glass button (iOS `BcubeSecondaryButtonStyle`).
class BcubeSecondaryButton extends StatelessWidget {
  const BcubeSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.icon,
    this.foreground = BcubeColors.textPrimary,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    return _PressScale(
      child: Opacity(
        opacity: enabled || loading ? 1 : 0.5,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(BcubeRadius.md),
            border: Border.all(color: BcubeColors.panelStroke),
          ),
          child: _ButtonBody(
            label: label,
            icon: icon,
            loading: loading,
            onPressed: enabled ? onPressed : null,
            foreground: foreground,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _ButtonBody extends StatelessWidget {
  const _ButtonBody({
    required this.label,
    required this.icon,
    required this.loading,
    required this.onPressed,
    required this.foreground,
    required this.fontWeight,
  });

  final String label;
  final IconData? icon;
  final bool loading;
  final VoidCallback? onPressed;
  final Color foreground;
  final FontWeight fontWeight;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(fontSize: 16, fontWeight: fontWeight, color: foreground);
    // One node with label and tap: the label outside the InkWell, so its tap action merges into
    // the labelled node (inside, a screen reader would find an unnamed tappable around the label).
    // Own node: without it the button role merges into the parent, and a screen reader reads a
    // whole card (text and button) as one button.
    return Semantics(
      container: true,
      button: true,
      enabled: onPressed != null,
      label: label,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(BcubeRadius.md),
          onTap: onPressed,
          child: ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
              child: Center(
                child: loading
                    ? SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.4, color: foreground),
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (icon != null) ...[Icon(icon, size: 18, color: foreground), const SizedBox(width: 8)],
                          Flexible(
                            // Two lines at large text sizes rather than cut off.
                            child: Text(
                              label,
                              style: style,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Shrinks slightly while pressed, like the iOS button styles.
class _PressScale extends StatefulWidget {
  const _PressScale({required this.child});

  final Widget child;

  @override
  State<_PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<_PressScale> {
  bool _pressed = false;

  void _set(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(scale: _pressed ? 0.98 : 1, duration: const Duration(milliseconds: 90), child: widget.child),
    );
  }
}
