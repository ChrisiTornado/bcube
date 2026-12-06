import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';

/// Asks before an action that cannot be undone. Returns true only when [confirmLabel] is tapped.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String? dismissLabel,
  bool destructive = false,
}) async {
  final l10n = AppLocalizations.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: BcubeColors.backgroundMiddle,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BcubeRadius.lg),
        side: const BorderSide(color: BcubeColors.panelStroke),
      ),
      title: Text(title, style: BcubeTextStyles.title),
      content: Text(message, style: BcubeTextStyles.bodySecondary),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(dismissLabel ?? l10n.cancel, style: const TextStyle(color: BcubeColors.textSecondary)),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(
            confirmLabel,
            style: TextStyle(color: destructive ? BcubeColors.danger : BcubeColors.accent, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
