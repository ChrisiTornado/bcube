import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_messenger.dart';
import '../../../app/theme.dart';
import '../../../core/models/user.dart';
import '../../../core/session/session_controller.dart';
import '../../../core/users/user_repository.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/forms/form_widgets.dart';
import '../../../shared/forms/submit_state.dart';
import '../../../shared/widgets/bcube_card.dart';
import '../../../shared/widgets/buttons.dart';
import '../../../shared/widgets/screens.dart';

/// Optional invoice address: company, VAT ID, street, postcode, city, country (web: profile,
/// "Rechnungsadresse"). The address is complete or empty; company and VAT ID need it.
class BillingAddressScreen extends ConsumerStatefulWidget {
  const BillingAddressScreen({super.key});

  @override
  ConsumerState<BillingAddressScreen> createState() => _BillingAddressScreenState();
}

class _BillingAddressScreenState extends ConsumerState<BillingAddressScreen> with SubmitState {
  final _formKey = GlobalKey<FormState>();
  late final BillingAddress? _original = ref.read(sessionControllerProvider).value?.user.billingAddress;
  late final _company = TextEditingController(text: _original?.company);
  late final _vatId = TextEditingController(text: _original?.vatId);
  late final _street = TextEditingController(text: _original?.street);
  late final _plz = TextEditingController(text: _original?.plz);
  late final _city = TextEditingController(text: _original?.city);
  late final _country = TextEditingController(text: _original?.country ?? 'Österreich');

  List<TextEditingController> get _all => [_company, _vatId, _street, _plz, _city, _country];

  @override
  void dispose() {
    for (final controller in _all) {
      controller.dispose();
    }
    super.dispose();
  }

  String? _clean(TextEditingController controller) {
    final value = controller.text.trim();
    return value.isEmpty ? null : value;
  }

  /// Street, postcode, city and country together; required as soon as anything but the country is set.
  bool get _addressNeeded => [_company, _vatId, _street, _plz, _city].any((c) => c.text.trim().isNotEmpty);

  String? _addressPart(String? value) {
    if (!_addressNeeded) return null;
    return (value ?? '').trim().isEmpty ? AppLocalizations.of(context).validationRequiredField : null;
  }

  Future<void> _save({bool clear = false}) async {
    if (!clear && !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final billing = clear || !_addressNeeded
        ? null
        : BillingAddress(
            company: _clean(_company),
            vatId: _clean(_vatId),
            street: _clean(_street),
            plz: _clean(_plz),
            city: _clean(_city),
            country: _clean(_country),
          );
    final ok = await runSubmit(() async {
      final result = await ref.read(userRepositoryProvider).updateBilling(billing);
      final session = ref.read(sessionControllerProvider.notifier);
      final current = ref.read(sessionControllerProvider).value?.user;
      if (current != null) await session.updateUser(current.copyWith(billingAddress: result.user.billingAddress));
      showAppMessage(ref, result.message);
    });
    if (ok && mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    Widget field(TextEditingController controller, String label, {String? Function(String?)? validator, int? max}) =>
        BcubeTextField(
          controller: controller,
          label: label,
          textCapitalization: TextCapitalization.words,
          validator: (value) {
            if ((value ?? '').trim().length > (max ?? 100)) return l10n.validationMaxLength(max ?? 100);
            return validator?.call(value);
          },
        );
    return DetailPage(
      title: l10n.settingsBilling,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(BcubeSpacing.md, BcubeSpacing.xs, BcubeSpacing.md, BcubeSpacing.xl),
        children: [
          Text(l10n.billingHint, style: BcubeTextStyles.bodySecondary),
          const SizedBox(height: BcubeSpacing.md),
          BcubeCard(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  field(_company, l10n.billingCompany),
                  formGap,
                  field(_vatId, l10n.billingVatId, max: 20),
                  formGap,
                  field(_street, l10n.billingStreet, validator: _addressPart),
                  formGap,
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(width: 120, child: field(_plz, l10n.adminStudioPlz, validator: _addressPart, max: 10)),
                      const SizedBox(width: BcubeSpacing.sm),
                      Expanded(child: field(_city, l10n.adminStudioCity, validator: _addressPart, max: 60)),
                    ],
                  ),
                  formGap,
                  field(_country, l10n.adminStudioCountry, validator: _addressPart, max: 60),
                  FormErrorText(submitError),
                  const SizedBox(height: BcubeSpacing.lg),
                  BcubePrimaryButton(label: l10n.save, loading: submitting, onPressed: _save),
                ],
              ),
            ),
          ),
          if (_original != null) ...[
            const SizedBox(height: BcubeSpacing.lg),
            BcubeSecondaryButton(
              label: l10n.billingRemove,
              icon: Icons.delete_rounded,
              foreground: BcubeColors.danger,
              onPressed: submitting ? null : () => _save(clear: true),
            ),
          ],
        ],
      ),
    );
  }
}
