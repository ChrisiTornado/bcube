import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/app_messenger.dart';
import '../../../../app/routes.dart';
import '../../../../app/theme.dart';
import '../../../../core/admin/admin_user_repository.dart';
import '../../../../core/models/user.dart';
import '../../../../core/network/api_error_text.dart';
import '../../../../core/session/session_controller.dart';
import '../../../../core/time/vienna_time.dart';
import '../../../bookings/application/booking_providers.dart';
import '../../../bookings/presentation/booking_status_text.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/forms/form_widgets.dart';
import '../../../../shared/forms/submit_state.dart';
import '../../../../shared/validation/validators.dart';
import '../../../../shared/widgets/async_value_view.dart';
import '../../../../shared/widgets/bcube_card.dart';
import '../../../../shared/widgets/buttons.dart';
import '../../../../shared/widgets/detail_row.dart';
import '../../../../shared/widgets/dialogs.dart';
import '../../../../shared/widgets/headers.dart';
import '../../../../shared/widgets/screens.dart';
import '../application/admin_user_providers.dart';

/// Admin: edit any account including its role, or delete it (web: update/delete user dialogs).
/// The admin's own account is edited in the profile; here its role and deletion are locked,
/// so nobody locks themselves out by accident (the backend does not prevent it).
class AdminUserScreen extends ConsumerWidget {
  const AdminUserScreen({super.key, required this.userId});

  final int userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return DetailPage(
      title: l10n.adminUserTitle(userId),
      child: AsyncValueView(
        value: ref.watch(adminUserProvider(userId)),
        loadingMessage: l10n.adminUserLoading,
        onRetry: () => ref.invalidate(adminUserProvider(userId)),
        data: (user) => _AdminUserForm(key: ValueKey(user), user: user),
      ),
    );
  }
}

class _AdminUserForm extends ConsumerStatefulWidget {
  const _AdminUserForm({super.key, required this.user});

  final User user;

  @override
  ConsumerState<_AdminUserForm> createState() => _AdminUserFormState();
}

class _AdminUserFormState extends ConsumerState<_AdminUserForm> with SubmitState {
  final _formKey = GlobalKey<FormState>();
  late final _firstName = TextEditingController(text: widget.user.firstName);
  late final _lastName = TextEditingController(text: widget.user.lastName);
  late final _email = TextEditingController(text: widget.user.email);
  late final _phone = TextEditingController(text: widget.user.phone);
  late bool _isAdmin = widget.user.isAdmin;
  bool _deleting = false;

  bool get _isSelf => ref.read(sessionControllerProvider).value?.user.id == widget.user.id;

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _email.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final l10n = AppLocalizations.of(context);
    final ok = await runSubmit(() async {
      await ref
          .read(adminUserRepositoryProvider)
          .updateUser(
            widget.user,
            firstName: _firstName.text,
            lastName: _lastName.text,
            email: _email.text,
            phone: _phone.text,
            isAdmin: _isAdmin,
          );
    });
    if (!ok) return;
    showAppMessage(ref, l10n.adminUserSaved);
    refreshAdminUsers(ref);
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.adminUserDeleteTitle,
      message: l10n.adminUserDeleteMessage(widget.user.displayName),
      confirmLabel: l10n.adminUserDelete,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => _deleting = true);
    try {
      await ref.read(adminUserRepositoryProvider).deleteUser(widget.user.id);
      showAppMessage(ref, l10n.adminUserDeleted);
      refreshAdminUsers(ref);
      if (mounted) context.pop();
    } on Exception catch (error) {
      showAppMessage(ref, error.describe(l10n));
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final self = _isSelf;
    return ListView(
      padding: const EdgeInsets.fromLTRB(BcubeSpacing.md, BcubeSpacing.xs, BcubeSpacing.md, BcubeSpacing.xl),
      children: [
        if (self) ...[
          BcubeCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.adminUserSelf, style: BcubeTextStyles.bodySecondary),
                const SizedBox(height: BcubeSpacing.sm),
                BcubeSecondaryButton(
                  label: l10n.adminUserOpenProfile,
                  icon: Icons.person_rounded,
                  onPressed: () => context.go(AppRoutes.adminProfile),
                ),
              ],
            ),
          ),
          const SizedBox(height: BcubeSpacing.md),
        ],
        BcubeCard(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                BcubeTextField(
                  controller: _firstName,
                  label: l10n.firstNameLabel,
                  enabled: !self,
                  textCapitalization: TextCapitalization.words,
                  validator: Validators.required(l10n.validationFirstName),
                ),
                formGap,
                BcubeTextField(
                  controller: _lastName,
                  label: l10n.lastNameLabel,
                  enabled: !self,
                  textCapitalization: TextCapitalization.words,
                  validator: Validators.required(l10n.validationLastName),
                ),
                formGap,
                BcubeTextField(
                  controller: _email,
                  label: l10n.emailLabel,
                  enabled: !self,
                  keyboardType: TextInputType.emailAddress,
                  validator: Validators.email(l10n),
                ),
                formGap,
                BcubeTextField(
                  controller: _phone,
                  label: l10n.phoneLabel,
                  enabled: !self,
                  keyboardType: TextInputType.phone,
                  validator: Validators.phone(l10n),
                ),
                formGap,
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.adminUserRoleAdmin, style: BcubeTextStyles.body),
                  subtitle: Text(l10n.adminUserRoleHint, style: BcubeTextStyles.caption),
                  value: _isAdmin,
                  onChanged: self ? null : (value) => setState(() => _isAdmin = value),
                ),
                FormErrorText(submitError),
                if (!self) ...[
                  const SizedBox(height: BcubeSpacing.lg),
                  BcubePrimaryButton(label: l10n.save, loading: submitting, onPressed: _save),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: BcubeSpacing.md),
        _AccountData(user: widget.user),
        const SizedBox(height: BcubeSpacing.md),
        _UserBookings(userId: widget.user.id),
        const SizedBox(height: BcubeSpacing.md),
        BcubeSecondaryButton(
          label: l10n.adminUserPayments,
          icon: Icons.receipt_long_rounded,
          onPressed: () => context.go(AppRoutes.adminUserPayments(widget.user.id)),
        ),
        if (!self) ...[
          const SizedBox(height: BcubeSpacing.xl),
          BcubeSecondaryButton(
            label: l10n.adminUserDelete,
            icon: Icons.person_remove_rounded,
            foreground: BcubeColors.danger,
            loading: _deleting,
            onPressed: _delete,
          ),
        ],
      ],
    );
  }
}

/// What the form above does not show.
class _AccountData extends StatelessWidget {
  const _AccountData({required this.user});

  final User user;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final town = [user.plz, user.city].whereType<String>().where((part) => part.isNotEmpty).join(' ');
    final address = [user.street, town, user.country].whereType<String>().where((part) => part.isNotEmpty).join(', ');
    return BcubeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionEyebrow(title: l10n.adminUserData),
          const SizedBox(height: BcubeSpacing.xs),
          DetailRow(label: l10n.bookingDetailAddress, value: address.isEmpty ? '–' : address),
          DetailRow(
            label: l10n.adminUserEmailVerified,
            value: switch (user.emailVerified) {
              true => l10n.adminUserYes,
              false => l10n.adminUserNo,
              null => '–',
            },
          ),
          DetailRow(
            label: l10n.adminUserSignIn,
            value: user.isGoogleAccount
                ? 'Google'
                : user.isAppleAccount
                ? 'Apple'
                : l10n.emailLabel,
          ),
          DetailRow(label: l10n.adminUserLanguage, value: user.language == 'en' ? 'English' : 'Deutsch'),
        ],
      ),
    );
  }
}

class _UserBookings extends ConsumerWidget {
  const _UserBookings({required this.userId});

  final int userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final bookings = ref.watch(adminUserBookingsProvider(userId));
    return BcubeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionEyebrow(title: l10n.adminUserBookings),
          const SizedBox(height: BcubeSpacing.xs),
          ...switch (bookings) {
            AsyncData(value: final all) when all.isEmpty => [
              Text(l10n.adminUserNoBookings, style: BcubeTextStyles.bodySecondary),
            ],
            AsyncData(value: final all) => [
              for (final booking in all)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(booking.studioName(l10n), style: BcubeTextStyles.body),
                  subtitle: Text(
                    '${ViennaTime.formatDate(booking.start)} · ${booking.timeLabel}\n${booking.statusLabel(l10n)}',
                    style: BcubeTextStyles.caption,
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded, color: BcubeColors.textSecondary),
                  onTap: () => context.go(AppRoutes.adminBookingDetail(booking.id)),
                ),
            ],
            AsyncError(:final error) => [Text(error.describe(l10n), style: BcubeTextStyles.error)],
            _ => [const Center(child: CircularProgressIndicator())],
          },
        ],
      ),
    );
  }
}
