import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/models/user.dart';
import '../../l10n/app_localizations.dart';
import 'form_widgets.dart';

/// The four address fields of the profile (registration, completing the profile, editing it).
class AddressControllers {
  AddressControllers([User? user])
    : street = TextEditingController(text: user?.street),
      plz = TextEditingController(text: user?.plz),
      city = TextEditingController(text: user?.city),
      country = TextEditingController(text: (user?.country ?? '').isEmpty ? 'Österreich' : user!.country);

  final TextEditingController street;
  final TextEditingController plz;
  final TextEditingController city;
  final TextEditingController country;

  /// Fills in what a freshly loaded profile has (the session may not carry the address).
  void fill(User user) {
    if ((user.street ?? '').isNotEmpty) street.text = user.street!;
    if ((user.plz ?? '').isNotEmpty) plz.text = user.plz!;
    if ((user.city ?? '').isNotEmpty) city.text = user.city!;
    if ((user.country ?? '').isNotEmpty) country.text = user.country!;
  }

  void dispose() {
    for (final controller in [street, plz, city, country]) {
      controller.dispose();
    }
  }
}

/// Street; postcode and city in one row; country. Limits as in user-service's validation.
class AddressFields extends StatelessWidget {
  const AddressFields({super.key, required this.controllers, this.onSubmitted});

  final AddressControllers controllers;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    String? Function(String?) check(String message, int max) => (value) {
      final text = value?.trim() ?? '';
      if (text.isEmpty) return message;
      return text.length > max ? l10n.validationMaxLength(max) : null;
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BcubeTextField(
          controller: controllers.street,
          label: l10n.addressStreet,
          textCapitalization: TextCapitalization.words,
          autofillHints: const [AutofillHints.streetAddressLine1],
          validator: check(l10n.validationStreet, 100),
        ),
        formGap,
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 110,
              child: BcubeTextField(
                controller: controllers.plz,
                label: l10n.addressPlz,
                keyboardType: TextInputType.streetAddress,
                autofillHints: const [AutofillHints.postalCode],
                validator: check(l10n.validationPlzRequired, 10),
              ),
            ),
            const SizedBox(width: BcubeSpacing.sm),
            Expanded(
              child: BcubeTextField(
                controller: controllers.city,
                label: l10n.addressCity,
                textCapitalization: TextCapitalization.words,
                autofillHints: const [AutofillHints.addressCity],
                validator: check(l10n.validationCity, 60),
              ),
            ),
          ],
        ),
        formGap,
        BcubeTextField(
          controller: controllers.country,
          label: l10n.addressCountry,
          textCapitalization: TextCapitalization.words,
          autofillHints: const [AutofillHints.countryName],
          textInputAction: onSubmitted == null ? TextInputAction.next : TextInputAction.done,
          onSubmitted: onSubmitted,
          validator: check(l10n.validationCountry, 60),
        ),
      ],
    );
  }
}
