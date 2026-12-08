import 'dart:ui' show Color;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_stripe/flutter_stripe.dart';

import '../../app/theme.dart';
import '../config/env.dart';
import '../models/user.dart';

/// URL scheme Stripe returns to after a redirect-based payment method (e.g. EPS) on iOS.
/// Registered in ios/Runner/Info.plist (CFBundleURLTypes).
const stripeUrlScheme = 'at.bcube.app';

enum PaymentSheetResult { completed, canceled }

/// Stripe failed or refused (declined card, network, configuration). [message] is Stripe's
/// localised text when it has one.
class PaymentSheetException implements Exception {
  const PaymentSheetException([this.message]);

  final String? message;

  @override
  String toString() => 'PaymentSheetException($message)';
}

/// The user's Stripe customer and a short-lived session for their saved cards.
typedef WalletCustomer = ({String customerId, String sessionClientSecret});

/// Collects a payment (PaymentIntent) or verifies a card without charging it (SetupIntent)
/// in Stripe's native sheet. An interface so tests and widget tests do without the native SDK.
abstract interface class PaymentSheet {
  /// Shows the sheet for [clientSecret]; [setupOnly] for a SetupIntent (card check, no charge).
  /// With [customer] the sheet offers the saved cards and to save this one.
  /// Returns [PaymentSheetResult.canceled] when the user closes it; throws
  /// [PaymentSheetException] when Stripe fails.
  /// [user]'s name, email, phone and address are passed on, so the sheet asks only for the card.
  Future<PaymentSheetResult> present({
    required String clientSecret,
    required bool setupOnly,
    WalletCustomer? customer,
    User? user,
  });
}

/// Stripe wants ISO codes; the profile stores the country as typed (German name).
const _countryCodes = {
  'österreich': 'AT',
  'austria': 'AT',
  'at': 'AT',
  'deutschland': 'DE',
  'germany': 'DE',
  'de': 'DE',
  'schweiz': 'CH',
  'switzerland': 'CH',
  'ch': 'CH',
  'liechtenstein': 'LI',
  'italien': 'IT',
  'italy': 'IT',
  'slowenien': 'SI',
  'slowakei': 'SK',
  'tschechien': 'CZ',
  'ungarn': 'HU',
  'kroatien': 'HR',
  'polen': 'PL',
  'frankreich': 'FR',
  'niederlande': 'NL',
  'belgien': 'BE',
  'luxemburg': 'LU',
  'spanien': 'ES',
};

/// The account as Stripe billing details, or null when the address can't be passed on (then the
/// sheet asks for what the card needs). Same as the web's billingDetailsOf.
BillingDetails? billingDetailsOf(User? user) {
  final country = _countryCodes[(user?.country ?? '').trim().toLowerCase()];
  if (user == null || country == null || !user.hasAddress) return null;
  return BillingDetails(
    name: user.displayName,
    email: user.email,
    phone: user.phone,
    address: Address(
      line1: user.street!.trim(),
      line2: null,
      city: user.city!.trim(),
      postalCode: user.plz!.trim(),
      country: country,
      state: null,
    ),
  );
}

class StripePaymentSheet implements PaymentSheet {
  /// Set up on the first payment, not at app start: most sessions never pay.
  static Future<void>? _setup;

  static Future<void> _ensureSetUp() => _setup ??= () async {
    Stripe.publishableKey = Env.stripePublishableKey;
    Stripe.urlScheme = stripeUrlScheme;
    if (Env.appleMerchantId.isNotEmpty) Stripe.merchantIdentifier = Env.appleMerchantId;
    await Stripe.instance.applySettings();
  }();

  @override
  Future<PaymentSheetResult> present({
    required String clientSecret,
    required bool setupOnly,
    WalletCustomer? customer,
    User? user,
  }) async {
    final billing = billingDetailsOf(user);
    // A build without STRIPE_PUBLISHABLE_KEY (see env/*.example.json) cannot take payments.
    if (Env.stripePublishableKey.isEmpty) {
      debugPrint('Stripe: STRIPE_PUBLISHABLE_KEY is not set');
      throw const PaymentSheetException();
    }
    try {
      await _ensureSetUp();
      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          paymentIntentClientSecret: setupOnly ? null : clientSecret,
          setupIntentClientSecret: setupOnly ? clientSecret : null,
          merchantDisplayName: 'bcube',
          customerId: customer?.customerId,
          customerSessionClientSecret: customer?.sessionClientSecret,
          // Wallets only for a payment; a card check takes a real card. Apple Pay needs the
          // merchant id, Google Pay the manifest entry (android/app/src/main/AndroidManifest.xml).
          applePay: setupOnly || Env.appleMerchantId.isEmpty
              ? null
              : const PaymentSheetApplePay(merchantCountryCode: 'AT'),
          googlePay: setupOnly
              ? null
              : PaymentSheetGooglePay(
                  merchantCountryCode: 'AT',
                  currencyCode: 'EUR',
                  testEnv: Env.stripePublishableKey.startsWith('pk_test_'),
                ),
          returnURL: '$stripeUrlScheme://stripe-redirect',
          // From the account: only the card is typed in.
          billingDetails: billing,
          billingDetailsCollectionConfiguration: billing == null
              ? null
              : const BillingDetailsCollectionConfiguration(
                  name: CollectionMode.never,
                  email: CollectionMode.never,
                  phone: CollectionMode.never,
                  address: AddressCollectionMode.never,
                  attachDefaultsToPaymentMethod: true,
                ),
          appearance: _appearance,
        ),
      );
      await Stripe.instance.presentPaymentSheet();
      return PaymentSheetResult.completed;
    } on StripeException catch (error) {
      if (error.error.code == FailureCode.Canceled) return PaymentSheetResult.canceled;
      throw PaymentSheetException(error.error.localizedMessage ?? error.error.message);
    } on StripeConfigException catch (error) {
      // Developer text ("Publishable key is not set"); the user gets the generic message.
      _setup = null;
      debugPrint('Stripe: ${error.message}');
      throw const PaymentSheetException();
    } on Exception catch (error) {
      // Native SDK failures (PlatformException, ...): retried with a fresh setup next time.
      _setup = null;
      debugPrint('Stripe: $error');
      throw const PaymentSheetException();
    }
  }

  // The app's dark look; Stripe picks matching text colours for the rest.
  static const _appearance = PaymentSheetAppearance(
    colors: PaymentSheetAppearanceColors(
      primary: BcubeColors.accent,
      background: BcubeColors.backgroundMiddle,
      componentBackground: BcubeColors.backgroundTop,
      componentBorder: BcubeColors.fieldStroke,
      componentDivider: BcubeColors.fieldStroke,
      componentText: BcubeColors.textPrimary,
      primaryText: BcubeColors.textPrimary,
      secondaryText: BcubeColors.textSecondary,
      placeholderText: BcubeColors.textSecondary,
      icon: BcubeColors.textSecondary,
      error: BcubeColors.danger,
    ),
    shapes: PaymentSheetShape(borderRadius: BcubeRadius.md),
    primaryButton: PaymentSheetPrimaryButtonAppearance(
      colors: PaymentSheetPrimaryButtonTheme(
        light: PaymentSheetPrimaryButtonThemeColors(background: BcubeColors.accent, text: Color(0xFF000000)),
        dark: PaymentSheetPrimaryButtonThemeColors(background: BcubeColors.accent, text: Color(0xFF000000)),
      ),
    ),
  );
}

final paymentSheetProvider = Provider<PaymentSheet>((ref) => StripePaymentSheet());
