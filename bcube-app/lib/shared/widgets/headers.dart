import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import 'brand.dart';

/// Top bar of a tab's root screen: centred title, small logo on the right (iOS `RootTabHeader`).
class RootTabHeader extends StatelessWidget {
  const RootTabHeader({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => _HeaderBar(title: title);
}

/// Top bar of a pushed screen: round back button, title, logo (iOS `DetailScreenHeader`).
class DetailScreenHeader extends StatelessWidget {
  const DetailScreenHeader({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return _HeaderBar(
      title: title,
      leading: Material(
        color: BcubeColors.panelStrong.withValues(alpha: 0.72),
        shape: const CircleBorder(side: BorderSide(color: BcubeColors.panelStroke)),
        child: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          icon: const Icon(Icons.chevron_left_rounded, color: BcubeColors.textPrimary),
          onPressed: () => context.pop(),
        ),
      ),
    );
  }
}

/// Shared layout of both headers: centred title, optional leading widget, logo on the right.
class _HeaderBar extends StatelessWidget {
  const _HeaderBar({required this.title, this.leading});

  final String title;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 56),
              child: Semantics(
                header: true,
                child: Text(title, style: BcubeTextStyles.title, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ),
            if (leading != null) Align(alignment: Alignment.centerLeft, child: leading),
            const Align(
              alignment: Alignment.centerRight,
              child: BrandLogoMark(size: 36, cornerRadius: 10, showsShadow: false),
            ),
          ],
        ),
      ),
    );
  }
}

/// Section title with an optional trailing widget (iOS `AppSectionHeader`).
class AppSectionHeader extends StatelessWidget {
  const AppSectionHeader({super.key, required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: Row(
        children: [
          Expanded(
            child: Semantics(header: true, child: Text(title, style: BcubeTextStyles.title)),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Small uppercase accent label above a section (iOS `SectionEyebrow`).
class SectionEyebrow extends StatelessWidget {
  const SectionEyebrow({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Text(title.toUpperCase(), style: BcubeTextStyles.eyebrow);
}

/// Capsule with icon and text (iOS `BcubeTag`).
class BcubeTag extends StatelessWidget {
  const BcubeTag({super.key, required this.label, required this.icon, this.color = BcubeColors.textPrimary});

  final String label;
  final IconData icon;

  /// Icon and text colour, e.g. a status colour.
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: ShapeDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        shape: const StadiumBorder(side: BorderSide(color: BcubeColors.panelStroke)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          // Shrinks with an ellipsis instead of overflowing a narrow column.
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color),
            ),
          ),
        ],
      ),
    );
  }
}
