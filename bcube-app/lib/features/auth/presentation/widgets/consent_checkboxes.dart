import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../legal/legal_links.dart';

/// Terms + privacy policy, and being at least 18: both required by user-service at sign-up and
/// when the terms change.
class ConsentCheckboxes extends ConsumerWidget {
  const ConsentCheckboxes({
    super.key,
    required this.acceptTerms,
    required this.confirmAdult,
    required this.showErrors,
    required this.onAcceptTerms,
    required this.onConfirmAdult,
  });

  final bool acceptTerms;
  final bool confirmAdult;
  final bool showErrors;
  final ValueChanged<bool> onAcceptTerms;
  final ValueChanged<bool> onConfirmAdult;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    Widget box({
      required bool value,
      required ValueChanged<bool> onChanged,
      required String title,
      required String error,
    }) => CheckboxListTile(
      value: value,
      onChanged: (checked) => onChanged(checked ?? false),
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      activeColor: BcubeColors.accent,
      checkColor: Colors.black,
      title: Text(title, style: BcubeTextStyles.body),
      subtitle: showErrors && !value ? Text(error, style: BcubeTextStyles.error) : null,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        box(
          value: acceptTerms,
          onChanged: onAcceptTerms,
          title: l10n.registerAcceptTerms,
          error: l10n.registerTermsRequired,
        ),
        Wrap(
          children: [
            TextButton(onPressed: () => openLegalPage(ref, LegalSection.agb), child: Text(l10n.registerReadTerms)),
            TextButton(
              onPressed: () => openLegalPage(ref, LegalSection.datenschutz),
              child: Text(l10n.registerReadPrivacy),
            ),
          ],
        ),
        box(
          value: confirmAdult,
          onChanged: onConfirmAdult,
          title: l10n.registerConfirmAdult,
          error: l10n.registerAdultRequired,
        ),
      ],
    );
  }
}
