import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/app_messenger.dart';
import '../../../../app/theme.dart';
import '../../../../core/admin/admin_voucher_repository.dart';
import '../../../../core/models/payment.dart';
import '../../../../core/time/calendar_date.dart';
import '../../../../core/time/clock.dart';
import '../../../../core/time/vienna_time.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/forms/form_widgets.dart';
import '../../../../shared/forms/submit_state.dart';
import '../../../../shared/validation/validators.dart';
import '../../../../shared/widgets/bcube_card.dart';
import '../../../../shared/widgets/buttons.dart';
import '../../../../shared/widgets/screens.dart';
import '../application/admin_voucher_providers.dart';

/// "1,5" or "1.5" -> 1.5; null when not a number.
double? parseDecimal(String text) => double.tryParse(text.trim().replaceAll(',', '.'));

/// Admin: a new voucher. Exactly one discount value, matching the chosen type; the backend
/// stores whatever it gets, so the form makes sure the voucher makes sense.
class AdminVoucherFormScreen extends ConsumerStatefulWidget {
  const AdminVoucherFormScreen({super.key});

  @override
  ConsumerState<AdminVoucherFormScreen> createState() => _AdminVoucherFormScreenState();
}

class _AdminVoucherFormScreenState extends ConsumerState<AdminVoucherFormScreen> with SubmitState {
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();
  final _name = TextEditingController();
  final _value = TextEditingController();
  final _perUser = TextEditingController(text: '1');
  final _total = TextEditingController();
  DiscountType _type = DiscountType.percentage;
  CalendarDate? _expiry;
  bool _cardCheck = false;

  @override
  void dispose() {
    for (final controller in [_code, _name, _value, _perUser, _total]) {
      controller.dispose();
    }
    super.dispose();
  }

  VoucherDiscount _discount() {
    final value = parseDecimal(_value.text)!;
    return switch (_type) {
      DiscountType.fixedAmount => FixedAmountDiscount((value * 100).round()),
      DiscountType.freeHours => FreeHoursDiscount(value),
      _ => PercentageDiscount(value.round()),
    };
  }

  String? _validateValue(String? text, AppLocalizations l10n) {
    final value = parseDecimal(text ?? '');
    return switch (_type) {
      DiscountType.fixedAmount => value == null || value <= 0 ? l10n.validationPositiveAmount : null,
      DiscountType.freeHours => value == null || value <= 0 ? l10n.validationPositiveHours : null,
      _ => value == null || value != value.roundToDouble() || value < 1 || value > 100 ? l10n.validationPercent : null,
    };
  }

  String? _validateCount(String? text, AppLocalizations l10n, {bool optional = false}) {
    final trimmed = (text ?? '').trim();
    if (optional && trimmed.isEmpty) return null;
    final count = int.tryParse(trimmed);
    return count == null || count < 1 ? l10n.validationPositiveCount : null;
  }

  Future<void> _pickExpiry() async {
    final today = CalendarDate.ofInstant(ref.read(clockProvider)());
    final initial = _expiry ?? today;
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(initial.year, initial.month, initial.day),
      firstDate: DateTime(today.year, today.month, today.day),
      lastDate: DateTime(today.year + 5, 12, 31),
    );
    if (picked != null) setState(() => _expiry = CalendarDate(picked.year, picked.month, picked.day));
  }

  Future<void> _create() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final l10n = AppLocalizations.of(context);
    final ok = await runSubmit(() async {
      await ref
          .read(adminVoucherRepositoryProvider)
          .createVoucher(
            code: _code.text,
            name: _name.text,
            discount: _discount(),
            maxRedemptionsPerUser: int.parse(_perUser.text.trim()),
            maxRedemptionsTotal: int.tryParse(_total.text.trim()),
            // Valid through the whole chosen day in Vienna.
            expiresAt: _expiry?.atMinutes(24 * 60 - 1),
            requiresCardVerification: _cardCheck,
          );
    });
    if (!ok || !mounted) return;
    showAppMessage(ref, l10n.adminVoucherCreated);
    ref.invalidate(adminVouchersPageProvider);
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final decimal = [FilteringTextInputFormatter.allow(RegExp('[0-9.,]'))];
    final digits = [FilteringTextInputFormatter.digitsOnly];
    return DetailPage(
      title: l10n.adminVoucherNew,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(BcubeSpacing.md, BcubeSpacing.xs, BcubeSpacing.md, BcubeSpacing.xl),
        children: [
          BcubeCard(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  BcubeTextField(
                    controller: _code,
                    label: l10n.adminVoucherCode,
                    textCapitalization: TextCapitalization.characters,
                    validator: (value) => (value ?? '').trim().isEmpty || (value ?? '').trim().contains(' ')
                        ? l10n.validationVoucherCode
                        : null,
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: BcubeSpacing.xs),
                    child: Text(l10n.adminVoucherCodeHint, style: BcubeTextStyles.caption),
                  ),
                  formGap,
                  BcubeTextField(
                    controller: _name,
                    label: l10n.adminVoucherName,
                    textCapitalization: TextCapitalization.sentences,
                    validator: Validators.required(l10n.validationVoucherName),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: BcubeSpacing.xs),
                    child: Text(l10n.adminVoucherNameHint, style: BcubeTextStyles.caption),
                  ),
                  formGap,
                  Text(l10n.adminVoucherType, style: BcubeTextStyles.caption),
                  const SizedBox(height: BcubeSpacing.xs),
                  SegmentedButton<DiscountType>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(value: DiscountType.percentage, label: Text(l10n.adminVoucherTypePercent)),
                      ButtonSegment(value: DiscountType.fixedAmount, label: Text(l10n.adminVoucherTypeAmount)),
                      ButtonSegment(value: DiscountType.freeHours, label: Text(l10n.adminVoucherTypeHours)),
                    ],
                    selected: {_type},
                    onSelectionChanged: (selection) => setState(() {
                      _type = selection.single;
                      _value.clear();
                    }),
                  ),
                  formGap,
                  BcubeTextField(
                    // A new field per type, so an error for the old type does not linger.
                    key: ValueKey(_type),
                    controller: _value,
                    label: switch (_type) {
                      DiscountType.fixedAmount => l10n.adminVoucherAmount,
                      DiscountType.freeHours => l10n.adminVoucherHours,
                      _ => l10n.adminVoucherPercent,
                    },
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: decimal,
                    validator: (value) => _validateValue(value, l10n),
                  ),
                  formGap,
                  BcubeTextField(
                    controller: _perUser,
                    label: l10n.adminVoucherPerUser,
                    keyboardType: TextInputType.number,
                    inputFormatters: digits,
                    validator: (value) => _validateCount(value, l10n),
                  ),
                  formGap,
                  BcubeTextField(
                    controller: _total,
                    label: l10n.adminVoucherTotal,
                    keyboardType: TextInputType.number,
                    inputFormatters: digits,
                    validator: (value) => _validateCount(value, l10n, optional: true),
                  ),
                  formGap,
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.event_rounded),
                    title: Text(l10n.adminVoucherExpiry, style: BcubeTextStyles.body),
                    subtitle: Text(
                      _expiry == null ? l10n.adminVoucherNoExpiry : ViennaTime.formatBookingDate(_expiry!.noon),
                      style: BcubeTextStyles.caption,
                    ),
                    trailing: _expiry == null
                        ? null
                        : IconButton(
                            tooltip: l10n.adminVoucherNoExpiry,
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () => setState(() => _expiry = null),
                          ),
                    onTap: _pickExpiry,
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.adminVoucherCardCheck, style: BcubeTextStyles.body),
                    subtitle: Text(l10n.adminVoucherCardCheckHint, style: BcubeTextStyles.caption),
                    value: _cardCheck,
                    onChanged: (value) => setState(() => _cardCheck = value),
                  ),
                  FormErrorText(submitError),
                  const SizedBox(height: BcubeSpacing.lg),
                  BcubePrimaryButton(label: l10n.adminVoucherCreate, loading: submitting, onPressed: _create),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
