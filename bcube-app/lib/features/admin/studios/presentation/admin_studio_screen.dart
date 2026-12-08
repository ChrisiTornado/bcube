import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/app_messenger.dart';
import '../../../../app/theme.dart';
import '../../../../core/rules/rules.dart';
import '../../../../core/admin/admin_studio_repository.dart';
import '../../../../core/models/studio.dart';
import '../../../../core/network/api_error_text.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/forms/form_widgets.dart';
import '../../../../shared/forms/submit_state.dart';
import '../../../../shared/widgets/async_value_view.dart';
import '../../../../shared/widgets/bcube_card.dart';
import '../../../../shared/widgets/buttons.dart';
import '../../../../shared/widgets/dialogs.dart';
import '../../../../shared/widgets/headers.dart';
import '../../../../shared/widgets/screens.dart';
import '../../../studios/application/studio_providers.dart';
import '../../vouchers/presentation/admin_voucher_form_screen.dart' show parseDecimal;
import '../application/admin_studio_providers.dart';
import 'studio_equipment_editor.dart';
import 'studio_gallery_editor.dart';
import 'studio_pin_picker.dart';

/// Admin: create a cube ([studioId] null) or edit one, with its gallery; delete it (web: create
/// and update studio dialogs). Coordinates come from the map pin, or from the address (geocoded by
/// the backend).
class AdminStudioScreen extends ConsumerWidget {
  const AdminStudioScreen({super.key, this.studioId});

  final int? studioId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final id = studioId;
    // The image count comes from studio-service (GET /api/studios/rules).
    Widget withPolicy(Widget Function(StudioPolicy policy) form) => AsyncValueView(
      value: ref.watch(studioPolicyProvider),
      loadingMessage: l10n.adminStudioLoading,
      onRetry: () => ref.invalidate(studioPolicyProvider),
      data: form,
    );
    if (id == null) {
      return DetailPage(
        title: l10n.adminStudioNew,
        child: withPolicy((policy) => _StudioForm(policy: policy)),
      );
    }
    return DetailPage(
      title: l10n.adminStudioTitle,
      child: withPolicy(
        (policy) => AsyncValueView(
          value: ref.watch(studioProvider(id)),
          loadingMessage: l10n.adminStudioLoading,
          onRetry: () => ref.invalidate(studioProvider(id)),
          data: (studio) => _StudioForm(key: ValueKey(studio), studio: studio, policy: policy),
        ),
      ),
    );
  }
}

class _StudioForm extends ConsumerStatefulWidget {
  const _StudioForm({super.key, this.studio, required this.policy});

  final Studio? studio;
  final StudioPolicy policy;

  int get imageCount => policy.imageCount;

  @override
  ConsumerState<_StudioForm> createState() => _StudioFormState();
}

class _StudioFormState extends ConsumerState<_StudioForm> with SubmitState {
  final _formKey = GlobalKey<FormState>();
  late final Studio? _original = widget.studio;
  late final _smartlock = TextEditingController(text: _original?.smartlockId?.toString());
  late final _name = TextEditingController(text: _original?.name);
  late final _description = TextEditingController(text: _original?.description);
  late final _street = TextEditingController(text: _original?.street);
  late final _plz = TextEditingController(text: (_original?.plz ?? 0) > 0 ? '${_original!.plz}' : null);
  late final _city = TextEditingController(text: _original?.city ?? 'Wien');
  late final _country = TextEditingController(text: _original?.country ?? 'Österreich');
  late final _rate = TextEditingController(
    text: _original?.hourlyRateCents == null
        ? null
        : (_original!.hourlyRateCents! / 100).toStringAsFixed(2).replaceAll('.', ','),
  );

  late final _capacity = TextEditingController(text: _original?.capacity?.toString());
  late final _size = TextEditingController(text: _original?.sizeSqm?.toString());
  late final _houseRules = TextEditingController(text: _original?.houseRules);
  late final _accessInstructions = TextEditingController(text: _original?.accessInstructions);
  late final List<EquipmentRow> _equipment = [
    for (final item in _original?.equipment ?? const <EquipmentItem>[])
      EquipmentRow(category: item.category, name: item.name),
  ];

  /// The pin on the map, and whether the admin placed it (only then it is sent).
  late LatLng? _pin = _original != null && _original.hasCoordinates
      ? LatLng(_original.latitude!, _original.longitude!)
      : null;
  bool _pinMoved = false;
  late bool _active = _original?.isActive ?? true;
  late List<GalleryImage> _images = [for (final url in _original?.imageUrls ?? const <String>[]) StoredImage(url)];
  String? _imagesError;
  bool _deleting = false;

  bool get _isNew => _original == null;

  @override
  void dispose() {
    for (final controller in [
      _smartlock,
      _name,
      _description,
      _street,
      _plz,
      _city,
      _country,
      _rate,
      _capacity,
      _size,
      _houseRules,
      _accessInstructions,
      for (final row in _equipment) row.name,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  StudioDraft _draft() => StudioDraft(
    smartlockId: int.parse(_smartlock.text.trim()),
    name: _name.text,
    description: _description.text,
    street: _street.text,
    plz: int.parse(_plz.text.trim()),
    city: _city.text,
    country: _country.text,
    hourlyRateCents: (parseDecimal(_rate.text)! * 100).round(),
    latitude: _pinMoved ? _pin?.latitude : null,
    longitude: _pinMoved ? _pin?.longitude : null,
    isActive: _isNew ? null : _active,
    capacity: int.tryParse(_capacity.text.trim()),
    sizeSqm: int.tryParse(_size.text.trim()),
    houseRules: _houseRules.text,
    accessInstructions: _accessInstructions.text,
    equipment: [for (final row in _equipment) EquipmentItem(category: row.category, name: row.name.text.trim())],
  );

  /// Empty is fine; otherwise a whole number from 1 to [max].
  String? Function(String?) _optionalNumber(AppLocalizations l10n, int max) => (value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return null;
    final number = int.tryParse(trimmed);
    return number == null || number < 1 || number > max ? l10n.validationNumberRange(1, max) : null;
  };

  String? Function(String?) _optionalText(AppLocalizations l10n) =>
      (value) => (value ?? '').trim().length > widget.policy.maxTextLength
      ? l10n.validationMaxLength(widget.policy.maxTextLength)
      : null;

  void _resetPin() => setState(() {
    final original = _original;
    _pin = original != null && original.hasCoordinates ? LatLng(original.latitude!, original.longitude!) : null;
    _pinMoved = false;
  });

  bool get _galleryUnchanged {
    final original = [for (final url in _original?.imageUrls ?? const <String>[]) StoredImage(url)];
    return _images.length == original.length && _images.indexed.every((entry) => entry.$2 == original[entry.$1]);
  }

  /// The whole gallery as bytes; stored images are downloaded so the backend recognises them.
  Future<List<Uint8List>> _galleryBytes() async {
    final repository = ref.read(adminStudioRepositoryProvider);
    return [
      for (final image in _images)
        switch (image) {
          PickedImage(:final bytes) => bytes,
          StoredImage(:final url) => await repository.downloadImage(url),
        },
    ];
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final formValid = _formKey.currentState!.validate();
    setState(
      () =>
          _imagesError = _images.length == widget.imageCount ? null : l10n.adminStudioImagesMissing(widget.imageCount),
    );
    if (!formValid || _imagesError != null) return;
    FocusScope.of(context).unfocus();
    final repository = ref.read(adminStudioRepositoryProvider);
    final ok = await runSubmit(() async {
      final draft = _draft();
      if (_isNew) {
        await repository.createStudio(draft, await _galleryBytes());
      } else {
        await repository.updateStudio(_original!.id, draft, images: _galleryUnchanged ? null : await _galleryBytes());
      }
    });
    if (!ok || !mounted) return;
    showAppMessage(ref, _isNew ? l10n.adminStudioCreated : l10n.adminStudioSaved);
    refreshStudios(ref);
    if (_isNew) context.pop();
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final studio = _original!;
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.adminStudioDeleteTitle,
      message: l10n.adminStudioDeleteMessage(studio.name),
      confirmLabel: l10n.adminStudioDelete,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => _deleting = true);
    try {
      await ref.read(adminStudioRepositoryProvider).deleteStudio(studio.id);
      showAppMessage(ref, l10n.adminStudioDeleted);
      refreshStudios(ref);
      if (mounted) context.pop();
    } on Exception catch (error) {
      showAppMessage(ref, error.describe(l10n));
      if (mounted) setState(() => _deleting = false);
    }
  }

  String? Function(String?) _text(AppLocalizations l10n, {int max = 50}) => (value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return l10n.validationRequiredField;
    return trimmed.length > max ? l10n.validationMaxLength(max) : null;
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final digits = [FilteringTextInputFormatter.digitsOnly];
    return ListView(
      padding: const EdgeInsets.fromLTRB(BcubeSpacing.md, BcubeSpacing.xs, BcubeSpacing.md, BcubeSpacing.xl),
      children: [
        BcubeCard(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                BcubeTextField(
                  controller: _name,
                  label: l10n.adminStudioName,
                  textCapitalization: TextCapitalization.words,
                  validator: _text(l10n),
                ),
                formGap,
                BcubeTextField(
                  controller: _description,
                  label: l10n.adminStudioDescription,
                  textCapitalization: TextCapitalization.sentences,
                  keyboardType: TextInputType.multiline,
                  textInputAction: TextInputAction.newline,
                  maxLines: 6,
                  validator: _text(l10n, max: 1000),
                ),
                formGap,
                BcubeTextField(
                  controller: _rate,
                  label: l10n.adminStudioRate,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp('[0-9.,]'))],
                  validator: (value) {
                    final rate = parseDecimal(value ?? '');
                    return rate == null || rate <= 0 ? l10n.validationPositiveAmount : null;
                  },
                ),
                formGap,
                BcubeTextField(
                  controller: _smartlock,
                  label: l10n.adminStudioSmartlock,
                  keyboardType: TextInputType.number,
                  inputFormatters: digits,
                  validator: (value) => int.tryParse((value ?? '').trim()) == null ? l10n.validationWholeNumber : null,
                ),
                const SizedBox(height: BcubeSpacing.lg),
                SectionEyebrow(title: l10n.adminStudioRoom),
                const SizedBox(height: BcubeSpacing.sm),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: BcubeTextField(
                        controller: _capacity,
                        label: l10n.adminStudioCapacity,
                        keyboardType: TextInputType.number,
                        inputFormatters: digits,
                        validator: _optionalNumber(l10n, widget.policy.maxCapacity),
                      ),
                    ),
                    const SizedBox(width: BcubeSpacing.sm),
                    Expanded(
                      child: BcubeTextField(
                        controller: _size,
                        label: l10n.adminStudioSize,
                        keyboardType: TextInputType.number,
                        inputFormatters: digits,
                        validator: _optionalNumber(l10n, widget.policy.maxSizeSqm),
                      ),
                    ),
                  ],
                ),
                formGap,
                StudioEquipmentEditor(
                  rows: _equipment,
                  categories: widget.policy.equipmentCategories,
                  maxItems: widget.policy.maxEquipment,
                  onChanged: () => setState(() {}),
                ),
                formGap,
                BcubeTextField(
                  controller: _houseRules,
                  label: l10n.adminStudioHouseRules,
                  textCapitalization: TextCapitalization.sentences,
                  keyboardType: TextInputType.multiline,
                  textInputAction: TextInputAction.newline,
                  maxLines: 5,
                  validator: _optionalText(l10n),
                ),
                formGap,
                BcubeTextField(
                  controller: _accessInstructions,
                  label: l10n.adminStudioAccessInstructions,
                  textCapitalization: TextCapitalization.sentences,
                  keyboardType: TextInputType.multiline,
                  textInputAction: TextInputAction.newline,
                  maxLines: 4,
                  validator: _optionalText(l10n),
                ),
                Text(l10n.adminStudioAccessInstructionsHint, style: BcubeTextStyles.caption),
                const SizedBox(height: BcubeSpacing.lg),
                SectionEyebrow(title: l10n.adminStudioAddress),
                const SizedBox(height: BcubeSpacing.sm),
                BcubeTextField(
                  controller: _street,
                  label: l10n.adminStudioStreet,
                  textCapitalization: TextCapitalization.words,
                  validator: _text(l10n),
                ),
                formGap,
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 120,
                      child: BcubeTextField(
                        controller: _plz,
                        label: l10n.adminStudioPlz,
                        keyboardType: TextInputType.number,
                        inputFormatters: digits,
                        validator: (value) => (value ?? '').trim().length < 4 ? l10n.validationPlz : null,
                      ),
                    ),
                    const SizedBox(width: BcubeSpacing.sm),
                    Expanded(
                      child: BcubeTextField(
                        controller: _city,
                        label: l10n.adminStudioCity,
                        textCapitalization: TextCapitalization.words,
                        validator: _text(l10n),
                      ),
                    ),
                  ],
                ),
                formGap,
                BcubeTextField(
                  controller: _country,
                  label: l10n.adminStudioCountry,
                  textCapitalization: TextCapitalization.words,
                  validator: _text(l10n),
                ),
                const SizedBox(height: BcubeSpacing.lg),
                Text(l10n.adminStudioPosition, style: BcubeTextStyles.body),
                Text(l10n.adminStudioPositionHint, style: BcubeTextStyles.caption),
                const SizedBox(height: BcubeSpacing.sm),
                StudioPinPicker(
                  pin: _pin,
                  onChanged: (point) => setState(() {
                    _pin = point;
                    _pinMoved = true;
                  }),
                ),
                const SizedBox(height: BcubeSpacing.xs),
                if (_pin != null)
                  Text(
                    l10n.adminStudioCoordinates(_pin!.latitude.toStringAsFixed(5), _pin!.longitude.toStringAsFixed(5)),
                    style: BcubeTextStyles.caption,
                  ),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _pinMoved
                            ? l10n.adminStudioPositionManual
                            : (_isNew ? l10n.adminStudioPositionAuto : l10n.adminStudioPositionAutoEdit),
                        style: BcubeTextStyles.caption,
                      ),
                    ),
                    if (_pinMoved)
                      TextButton(
                        onPressed: _resetPin,
                        child: Text(l10n.adminStudioPositionReset, style: const TextStyle(color: BcubeColors.accent)),
                      ),
                  ],
                ),
                if (!_isNew) ...[
                  const SizedBox(height: BcubeSpacing.sm),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.adminStudioActive, style: BcubeTextStyles.body),
                    subtitle: Text(l10n.adminStudioActiveHint, style: BcubeTextStyles.caption),
                    value: _active,
                    onChanged: (value) => setState(() => _active = value),
                  ),
                ],
                const SizedBox(height: BcubeSpacing.lg),
                StudioGalleryEditor(
                  images: _images,
                  imageCount: widget.imageCount,
                  error: _imagesError,
                  onChanged: (images) => setState(() {
                    _images = images;
                    if (images.length == widget.imageCount) _imagesError = null;
                  }),
                ),
                FormErrorText(submitError),
                const SizedBox(height: BcubeSpacing.lg),
                BcubePrimaryButton(
                  label: _isNew ? l10n.adminStudioCreate : l10n.save,
                  loading: submitting,
                  onPressed: _save,
                ),
              ],
            ),
          ),
        ),
        if (!_isNew) ...[
          const SizedBox(height: BcubeSpacing.xl),
          BcubeSecondaryButton(
            label: l10n.adminStudioDelete,
            icon: Icons.delete_rounded,
            foreground: BcubeColors.danger,
            loading: _deleting,
            onPressed: _delete,
          ),
        ],
      ],
    );
  }
}
