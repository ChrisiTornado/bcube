// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get bookingStatusInSession => 'In session';

  @override
  String get visitEnterCodeFirst => 'Enter your access code at the door, then you can check in.';

  @override
  String get adminUserData => 'Account data';

  @override
  String get adminUserEmailVerified => 'Email confirmed';

  @override
  String get adminUserYes => 'Yes';

  @override
  String get adminUserNo => 'No';

  @override
  String get adminUserSignIn => 'Signs in with';

  @override
  String get adminUserLanguage => 'Language';

  @override
  String get adminUserBookings => 'Bookings';

  @override
  String get adminUserNoBookings => 'No bookings yet.';

  @override
  String get appTitle => 'bcube';

  @override
  String get tabStudios => 'Cubes';

  @override
  String get tabMap => 'Map';

  @override
  String get tabBookings => 'Bookings';

  @override
  String get tabCalendar => 'Calendar';

  @override
  String get tabSettings => 'Settings';

  @override
  String get tabAdminStudios => 'Studios';

  @override
  String get tabUsers => 'Users';

  @override
  String get loadingSession => 'Loading session …';

  @override
  String get loading => 'Loading …';

  @override
  String get retry => 'Try again';

  @override
  String get errorTitle => 'Something went wrong';

  @override
  String get loginTitle => 'Sign in';

  @override
  String get loginSubtitle => 'Sign in with your bcube account.';

  @override
  String get emailLabel => 'Email';

  @override
  String get passwordLabel => 'Password';

  @override
  String get loginButton => 'Sign in';

  @override
  String get loginBrowseAsGuest => 'Look around without signing in';

  @override
  String get guestBookingsTitle => 'Sign in to see your bookings';

  @override
  String get guestBookingsMessage => 'Once you\'re signed in, all your upcoming and past cube sessions appear here.';

  @override
  String get guestCalendarTitle => 'Your sessions in the calendar';

  @override
  String get guestCalendarMessage =>
      'Once you\'re signed in, your upcoming and past cube sessions appear here in the calendar.';

  @override
  String get guestSettingsTitle => 'Not signed in';

  @override
  String get guestSettingsMessage => 'Sign in or create an account to book cubes and see your bookings.';

  @override
  String get bookingSignInToBook => 'Sign in to book';

  @override
  String get validationEmail => 'Please enter a valid email address.';

  @override
  String get validationPasswordRequired => 'Please enter your password.';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get loginForgotPassword => 'Forgot password?';

  @override
  String get loginOr => 'or';

  @override
  String get loginWithGoogle => 'Sign in with Google';

  @override
  String get loginNoAccount => 'No account yet?';

  @override
  String get loginRegisterLink => 'Register';

  @override
  String get googleErrorGeneric => 'Signing in with Google failed.';

  @override
  String get googleErrorEmailUnverified => 'Your Google email address is not verified.';

  @override
  String get registerTitle => 'Register';

  @override
  String get registerSubtitle => 'Create your bcube account.';

  @override
  String get registerAcceptTerms => 'I agree to the terms and conditions and the privacy policy.';

  @override
  String get registerReadTerms => 'Read the terms';

  @override
  String get registerTermsRequired => 'Please agree to the terms and conditions and the privacy policy.';

  @override
  String get registerButton => 'Create account';

  @override
  String get registerHaveAccount => 'Already have an account?';

  @override
  String get registerLoginLink => 'Sign in';

  @override
  String get firstNameLabel => 'First name';

  @override
  String get lastNameLabel => 'Last name';

  @override
  String get phoneLabel => 'Phone number';

  @override
  String get validationFirstName => 'First name is required.';

  @override
  String get validationLastName => 'Last name is required.';

  @override
  String get validationPhone => 'Please enter a valid phone number.';

  @override
  String get validationPasswordLength => 'The password must be at least 8 characters long.';

  @override
  String get validationPasswordMismatch => 'The passwords don\'t match.';

  @override
  String get validationCode => 'Please enter the 6-digit code.';

  @override
  String get resetTitle => 'Reset password';

  @override
  String get resetSubtitle => 'Enter your email address and we\'ll send you a 6-digit code.';

  @override
  String get resetSendCode => 'Send code';

  @override
  String get resetCodeTitle => 'Enter code';

  @override
  String resetCodeSubtitle(String email) {
    return 'We sent a 6-digit code to $email.';
  }

  @override
  String get resetCodeLabel => 'Verification code';

  @override
  String get resetVerifyCode => 'Verify code';

  @override
  String get resetResendCode => 'Send code again';

  @override
  String get resetNewPasswordTitle => 'New password';

  @override
  String get resetNewPasswordSubtitle => 'Choose a new, secure password for your account.';

  @override
  String get newPasswordLabel => 'New password';

  @override
  String get confirmPasswordLabel => 'Repeat password';

  @override
  String get resetSavePassword => 'Save password';

  @override
  String get resetRestartTitle => 'Start over';

  @override
  String get resetRestartMessage => 'This request has expired. Please request a new code.';

  @override
  String get resetRestart => 'Request a new code';

  @override
  String get completeProfileTitle => 'Complete your profile';

  @override
  String get completeProfileSubtitle => 'We need a few more details before you can book.';

  @override
  String get completeProfileSave => 'Save and continue';

  @override
  String get profileSaved => 'Profile saved.';

  @override
  String get settingsAccount => 'Account';

  @override
  String get roleUser => 'User';

  @override
  String get roleAdmin => 'Administrator';

  @override
  String get logout => 'Sign out';

  @override
  String get serverSection => 'Server connection';

  @override
  String get serverHint => 'Only visible in debug builds. Leave empty to use the default server.';

  @override
  String serverCurrent(String url) {
    return 'Current: $url';
  }

  @override
  String get serverFieldLabel => 'Server URL, e.g. http://192.168.0.95:4200';

  @override
  String get serverInvalid => 'Please enter a valid http(s) address.';

  @override
  String get serverSaved => 'Server saved.';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get reset => 'Reset';

  @override
  String get paginationPrevious => 'Back';

  @override
  String get paginationNext => 'Next';

  @override
  String paginationPage(int current, int total) {
    return 'Page $current of $total';
  }

  @override
  String get paginationLoading => 'Loading the next page';

  @override
  String get errorNetwork => 'Couldn\'t connect to the server.';

  @override
  String get errorUnauthorized => 'Your session is no longer valid.';

  @override
  String get errorForbidden => 'You\'re not allowed to do this.';

  @override
  String get errorNotFound => 'The requested data wasn\'t found.';

  @override
  String get errorConflict => 'This couldn\'t be done because of a conflict.';

  @override
  String get errorBadRequest => 'The request couldn\'t be processed.';

  @override
  String get errorInvalidInput => 'The data you entered is invalid.';

  @override
  String get errorTooManyRequests => 'Too many requests in a short time. Please try again in a moment.';

  @override
  String get errorServer => 'The server is currently unavailable.';

  @override
  String get errorDecoding => 'The server\'s data couldn\'t be processed.';

  @override
  String get errorUnknown => 'The request couldn\'t be completed.';

  @override
  String get studiosLoading => 'Loading cubes …';

  @override
  String get studiosEmptyTitle => 'No cubes yet';

  @override
  String get studiosEmptyMessage => 'As soon as a cube can be booked, you\'ll find it here.';

  @override
  String pricePerHour(String price) {
    return '$price / hr';
  }

  @override
  String get studioAbout => 'About the cube';

  @override
  String studioImageSemantics(int index, int count) {
    return 'Image $index of $count';
  }

  @override
  String get studioCloseImage => 'Close';

  @override
  String get calendarPreviousMonth => 'Previous month';

  @override
  String get calendarNextMonth => 'Next month';

  @override
  String get bookingSectionTitle => 'Choose a time';

  @override
  String get bookingFrom => 'From';

  @override
  String get bookingUntil => 'Until';

  @override
  String get bookingBookedTimes => 'Already booked';

  @override
  String get bookingDayFree => 'Everything is still free on this day.';

  @override
  String get bookingAvailabilityError => 'The booked times couldn\'t be loaded. Booking isn\'t possible without them.';

  @override
  String get bookingProblemDayInPast => 'Bookings in the past aren\'t possible.';

  @override
  String get bookingProblemBeyondHorizon => 'You can\'t book that far ahead yet.';

  @override
  String get bookingProblemFullyBooked => 'This day is fully booked.';

  @override
  String get bookingProblemEndNotAfterStart => 'The end time must be after the start time.';

  @override
  String bookingProblemStartTooSoon(int minutes) {
    return 'Bookings are possible up to $minutes minutes before the start.';
  }

  @override
  String get bookingProblemOverlap => 'The selected time overlaps with an existing booking.';

  @override
  String get bookingNotBookable => 'This cube can\'t be booked right now.';

  @override
  String get bookingContinue => 'Continue';

  @override
  String bookingPickTime(String label) {
    return 'Choose $label';
  }

  @override
  String durationHours(int hours) {
    return '$hours hr';
  }

  @override
  String durationMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get checkoutTitle => 'Review booking';

  @override
  String get checkoutStudio => 'Cube';

  @override
  String get checkoutDate => 'Date';

  @override
  String get checkoutTime => 'Time';

  @override
  String get checkoutDuration => 'Duration';

  @override
  String get checkoutTotal => 'Total';

  @override
  String get checkoutBook => 'Book now';

  @override
  String get checkoutPaymentTitle => 'Payment open';

  @override
  String checkoutPaymentMessage(String amount) {
    return 'The time is reserved for you but not paid yet ($amount). Complete the payment or discard the booking to free the time again.';
  }

  @override
  String get checkoutDiscard => 'Discard booking';

  @override
  String get checkoutDiscarded => 'The booking was discarded.';

  @override
  String get checkoutBookPaid => 'Book with obligation to pay';

  @override
  String checkoutDiscount(String code) {
    return 'Voucher $code';
  }

  @override
  String get checkoutVoucherTitle => 'Voucher';

  @override
  String get checkoutVoucherField => 'Voucher code';

  @override
  String get checkoutVoucherApply => 'Redeem';

  @override
  String get checkoutVoucherRemove => 'Remove voucher';

  @override
  String checkoutVoucherApplied(String code, String amount) {
    return '“$code” applied: −$amount';
  }

  @override
  String get checkoutVoucherInvalid => 'The voucher couldn\'t be applied.';

  @override
  String checkoutCancellationNote(int hours, int percent, int noRefundHours) {
    return 'Free cancellation until $hours hours before the start, $percent % refund until $noRefundHours hours before, nothing after that.';
  }

  @override
  String checkoutHoldNote(int minutes) {
    return 'The time stays reserved for you for $minutes minutes. After that it\'s released again and nothing is charged.';
  }

  @override
  String get checkoutCardCheckTitle => 'Card check open';

  @override
  String get checkoutCardCheckMessage =>
      'Your voucher covers the whole booking. To prevent misuse we still check a card, without charging it.';

  @override
  String get checkoutPay => 'Pay now';

  @override
  String get checkoutCheckCard => 'Check card';

  @override
  String get checkoutPaying => 'Payment in progress …';

  @override
  String get checkoutConfirming => 'Confirming payment …';

  @override
  String get checkoutPaymentFailed => 'The payment failed. Please try again.';

  @override
  String get checkoutPaymentNotConfirmed =>
      'The payment couldn\'t be confirmed. The booking wasn\'t completed; please book again.';

  @override
  String get checkoutConfirmationPending =>
      'The confirmation is taking longer than expected. Please check your bookings again shortly.';

  @override
  String get paymentsTitle => 'Payment history';

  @override
  String get paymentsLoading => 'Loading payments …';

  @override
  String get paymentsEmptyTitle => 'No payments yet';

  @override
  String get paymentsEmptyMessage => 'As soon as you book a cube, you\'ll find the payment and the invoice here.';

  @override
  String get paymentsInvoice => 'Invoice';

  @override
  String paymentsCreditNote(String amount) {
    return 'Credit note $amount';
  }

  @override
  String paymentsDiscount(String amount) {
    return 'Voucher −$amount';
  }

  @override
  String paymentsRefunded(String amount) {
    return 'Refunded $amount';
  }

  @override
  String get paymentStatusPending => 'Pending';

  @override
  String get paymentStatusRequiresPayment => 'Payment pending';

  @override
  String get paymentStatusRequiresCardVerification => 'Card check pending';

  @override
  String get paymentStatusSucceeded => 'Paid';

  @override
  String get paymentStatusFailed => 'Failed';

  @override
  String get paymentStatusFree => 'Free';

  @override
  String get paymentStatusRefunded => 'Refunded';

  @override
  String get paymentStatusPartiallyRefunded => 'Partially refunded';

  @override
  String get paymentStatusCancelled => 'Cancelled';

  @override
  String get paymentStatusUnknown => 'Unknown';

  @override
  String get bookingsLoading => 'Loading bookings …';

  @override
  String get bookingsEmptyTitle => 'No bookings yet';

  @override
  String get bookingsEmptyMessage => 'Book a cube – your sessions will then appear here.';

  @override
  String get bookingsEmptyAction => 'View cubes';

  @override
  String get bookingStudioDeleted => 'Cube deleted';

  @override
  String get bookingStatusConfirmed => 'Confirmed';

  @override
  String get bookingStatusPending => 'Pending';

  @override
  String get bookingStatusDone => 'Completed';

  @override
  String get bookingStatusCancelled => 'Cancelled';

  @override
  String get bookingStatusFailed => 'Failed';

  @override
  String bookingTimeRange(String start, String end) {
    return '$start – $end';
  }

  @override
  String bookingDetailTitle(int id) {
    return 'Booking #$id';
  }

  @override
  String get bookingDetailLoading => 'Loading booking …';

  @override
  String get bookingDetailDate => 'Date';

  @override
  String get bookingDetailTime => 'Time';

  @override
  String get bookingDetailAddress => 'Address';

  @override
  String get bookingDetailCreatedAt => 'Booked on';

  @override
  String get bookingDetailPaid => 'Amount';

  @override
  String get bookingAccessCode => 'Access code';

  @override
  String get bookingAccessCodeHint => 'Enter this code on the cube\'s lock during your booking.';

  @override
  String bookingAccessCodeValidity(String from, String until) {
    return 'Valid from $from to $until';
  }

  @override
  String get bookingAccessCodeCopy => 'Copy code';

  @override
  String get bookingAccessCodeCopied => 'Access code copied';

  @override
  String get bookingCancel => 'Cancel booking';

  @override
  String get bookingCancelTitle => 'Cancel booking?';

  @override
  String bookingCancelMessage(String studio, String date) {
    return 'Your booking at $studio on $date will be cancelled.';
  }

  @override
  String bookingCancelRefund(int percent) {
    return '$percent % of the payment will be refunded automatically.';
  }

  @override
  String get bookingCancelConfirm => 'Cancel booking';

  @override
  String get bookingCancelKeep => 'Keep';

  @override
  String get bookingCancelPolicy =>
      'Full refund until 48 hours before the start, 50 % until 24 hours before, nothing after that. No cancellation after the start.';

  @override
  String get calendarLoading => 'Loading calendar …';

  @override
  String get calendarMonthEmpty => 'There are no upcoming or completed cube sessions this month.';

  @override
  String get calendarDayEmpty => 'There are no upcoming or completed cube sessions on this day.';

  @override
  String get calendarShowMonth => 'Whole month';

  @override
  String get calendarAllBookings => 'All bookings';

  @override
  String get mapLoading => 'Loading map …';

  @override
  String get mapErrorTitle => 'The cubes couldn\'t be loaded';

  @override
  String get mapEmptyTitle => 'No cubes on the map yet';

  @override
  String get mapEmptyMessage => 'As soon as a cube has a location, it appears here.';

  @override
  String get settingsLegal => 'Info & legal';

  @override
  String get legalImprint => 'Imprint';

  @override
  String get legalPrivacy => 'Privacy';

  @override
  String get legalTerms => 'Terms';

  @override
  String get profileTitle => 'Profile';

  @override
  String get profileGoogleHint => 'Your name and email come from your Google account and can\'t be changed here.';

  @override
  String get profileDelete => 'Delete account';

  @override
  String get profileDeleteTitle => 'Delete account?';

  @override
  String get profileDeleteMessage =>
      'Your account and your data will be deleted permanently. This can\'t be undone. Open bookings have to be cancelled first.';

  @override
  String get profileDeleteConfirm => 'Delete permanently';

  @override
  String get profileDeleted => 'Your account was deleted.';

  @override
  String get passwordChangeTitle => 'Change password';

  @override
  String passwordChangeIntro(String email) {
    return 'We\'ll send a 6-digit code to $email. You\'ll use it to set a new password.';
  }

  @override
  String get passwordChangeSendCode => 'Send code';

  @override
  String get bookingsFilterAll => 'All cubes';

  @override
  String get bookingsFilteredEmpty => 'No bookings in this cube.';

  @override
  String get adminBookingsEmpty => 'No bookings found.';

  @override
  String get adminFilterAllUsers => 'All users';

  @override
  String get adminFilterPickUser => 'Choose user';

  @override
  String get adminFilterSearch => 'Search name';

  @override
  String get adminFilterReset => 'Reset filters';

  @override
  String get bookingCustomer => 'Customer';

  @override
  String get bookingCustomerId => 'Customer ID';

  @override
  String get bookingCustomerName => 'Name';

  @override
  String get bookingCustomerDeleted => 'Account deleted';

  @override
  String get adminUsersLoading => 'Loading users …';

  @override
  String get adminUsersEmpty => 'No users found.';

  @override
  String adminUserTitle(int id) {
    return 'User #$id';
  }

  @override
  String get adminUserLoading => 'Loading user …';

  @override
  String get adminUserRoleAdmin => 'Administrator';

  @override
  String get adminUserRoleHint => 'Administrators manage cubes, users, bookings and vouchers.';

  @override
  String get adminUserGoogle => 'Google account';

  @override
  String get adminUserSaved => 'User saved.';

  @override
  String get adminUserSelf =>
      'This is your own account. Role and deletion are locked here; you change your data in the profile.';

  @override
  String get adminUserOpenProfile => 'Go to profile';

  @override
  String get adminUserDelete => 'Delete user';

  @override
  String get adminUserDeleteTitle => 'Delete user?';

  @override
  String adminUserDeleteMessage(String name) {
    return '$name and all data of the account will be deleted permanently. Open bookings have to be cancelled first.';
  }

  @override
  String get adminUserDeleted => 'User deleted.';

  @override
  String get settingsVouchers => 'Vouchers';

  @override
  String get settingsVouchersHint => 'Create and deactivate';

  @override
  String get adminVouchersLoading => 'Loading vouchers …';

  @override
  String get adminVouchersEmpty => 'No vouchers yet.';

  @override
  String get adminVoucherNew => 'New voucher';

  @override
  String get adminVoucherActive => 'Active';

  @override
  String get adminVoucherInactive => 'Deactivated';

  @override
  String get adminVoucherExpired => 'Expired';

  @override
  String adminVoucherExpires(String date) {
    return 'Valid until $date';
  }

  @override
  String adminVoucherLimits(int perUser, String total) {
    return '$perUser× per person$total';
  }

  @override
  String adminVoucherTotalLimit(int total) {
    return ', $total× in total';
  }

  @override
  String get adminVoucherCardCheck => 'Card check';

  @override
  String get adminVoucherDeactivate => 'Deactivate';

  @override
  String get adminVoucherDeactivateTitle => 'Deactivate voucher?';

  @override
  String adminVoucherDeactivateMessage(String code) {
    return '$code can no longer be redeemed afterwards. This can\'t be undone.';
  }

  @override
  String get adminVoucherDeactivated => 'Voucher deactivated.';

  @override
  String voucherDiscountPercent(int percent) {
    return '$percent % off';
  }

  @override
  String voucherDiscountAmount(String amount) {
    return '$amount off';
  }

  @override
  String voucherDiscountHours(String hours) {
    return '$hours hr free';
  }

  @override
  String get adminVoucherCode => 'Code';

  @override
  String get adminVoucherCodeHint => 'Stored in capitals, e.g. SUMMER25';

  @override
  String get adminVoucherName => 'Name';

  @override
  String get adminVoucherNameHint => 'Shown when booking';

  @override
  String get adminVoucherType => 'Type';

  @override
  String get adminVoucherTypePercent => 'Percent';

  @override
  String get adminVoucherTypeAmount => 'Amount';

  @override
  String get adminVoucherTypeHours => 'Free hours';

  @override
  String get adminVoucherPercent => 'Discount in %';

  @override
  String get adminVoucherAmount => 'Amount in €';

  @override
  String get adminVoucherHours => 'Hours';

  @override
  String get adminVoucherPerUser => 'Redemptions per person';

  @override
  String get adminVoucherTotal => 'Redemptions in total (optional)';

  @override
  String get adminVoucherExpiry => 'Expiry date';

  @override
  String get adminVoucherNoExpiry => 'No expiry date';

  @override
  String get adminVoucherCardCheckHint =>
      'For vouchers that cover the whole booking: check a card (without charging it) against repeated use.';

  @override
  String get adminVoucherCreate => 'Create voucher';

  @override
  String get adminVoucherCreated => 'Voucher created.';

  @override
  String get validationVoucherCode => 'Please enter a code without spaces.';

  @override
  String get validationVoucherName => 'Please enter a name.';

  @override
  String get validationPercent => 'Please enter a number from 1 to 100.';

  @override
  String get validationPositiveAmount => 'Please enter an amount above 0.';

  @override
  String get validationPositiveHours => 'Please enter a number of hours above 0 (quarter hours: 0.25).';

  @override
  String get validationPositiveCount => 'Please enter a whole number from 1.';

  @override
  String get adminUserPayments => 'View payments';

  @override
  String adminUserPaymentsTitle(String name) {
    return 'Payments of $name';
  }

  @override
  String get adminStudioNew => 'New cube';

  @override
  String get adminStudioTitle => 'Edit cube';

  @override
  String get adminStudioLoading => 'Loading cube …';

  @override
  String get adminStudioSmartlock => 'Smartlock ID';

  @override
  String get adminStudioName => 'Name';

  @override
  String get adminStudioDescription => 'Description';

  @override
  String get adminStudioStreet => 'Street';

  @override
  String get adminStudioPlz => 'Postcode';

  @override
  String get adminStudioCity => 'City';

  @override
  String get adminStudioCountry => 'Country';

  @override
  String get adminStudioRate => 'Price per hour in €';

  @override
  String get adminStudioAddress => 'Address';

  @override
  String adminStudioCoordinates(String lat, String lon) {
    return 'Coordinates: $lat, $lon';
  }

  @override
  String get adminStudioImages => 'Images';

  @override
  String adminStudioImagesHint(int count) {
    return 'Exactly $count images; the first is the preview.';
  }

  @override
  String adminStudioImagesCount(int current, int count) {
    return '$current of $count';
  }

  @override
  String get adminStudioImagesAdd => 'Add images';

  @override
  String get adminStudioImageRemove => 'Remove image';

  @override
  String get adminStudioImageLeft => 'Move forward';

  @override
  String adminStudioImagesMissing(int count) {
    return 'Please choose exactly $count images.';
  }

  @override
  String get adminStudioImagesFailed => 'The images couldn\'t be read.';

  @override
  String get adminStudioCreate => 'Create cube';

  @override
  String get adminStudioCreated => 'Cube created.';

  @override
  String get adminStudioSaved => 'Cube saved.';

  @override
  String get adminStudioInactive => 'Inactive';

  @override
  String get adminStudioDelete => 'Delete cube';

  @override
  String get adminStudioDeleteTitle => 'Delete cube?';

  @override
  String adminStudioDeleteMessage(String name) {
    return '$name will be deleted permanently. All bookings of this cube are cancelled, paid ones refunded and the access codes revoked.';
  }

  @override
  String get adminStudioDeleted => 'Cube deleted.';

  @override
  String get validationRequiredField => 'Please fill in.';

  @override
  String validationMaxLength(int max) {
    return 'At most $max characters.';
  }

  @override
  String get validationPlz => 'Please enter a valid postcode.';

  @override
  String get validationWholeNumber => 'Please enter a whole number.';

  @override
  String get adminRefund => 'Refund';

  @override
  String get adminRefundTitle => 'Refund payment';

  @override
  String adminRefundMessage(String paid, String refunded) {
    return 'Paid $paid, already refunded $refunded. Which share of the paid amount should go back?';
  }

  @override
  String adminRefundAmount(String amount) {
    return '$amount will be refunded.';
  }

  @override
  String get adminRefundHint => 'The booking stays. To cancel with a refund, use “Cancel booking”.';

  @override
  String get adminRefundDone => 'Refund initiated.';

  @override
  String get adminStudioActive => 'Bookable';

  @override
  String get adminStudioActiveHint =>
      'Off: the cube is hidden from customers and can\'t be booked. Existing bookings stay.';

  @override
  String get adminStudioPosition => 'Position on the map';

  @override
  String get adminStudioPositionHint => 'Tap the map to set the pin.';

  @override
  String get adminStudioPositionAuto => 'Without a pin, the position is taken from the address.';

  @override
  String get adminStudioPositionAutoEdit =>
      'Without moving the pin the position stays; if the address changes, it\'s determined again.';

  @override
  String get adminStudioPositionManual => 'Pin set by hand.';

  @override
  String get adminStudioPositionReset => 'Take from address';

  @override
  String visitCheckInOpensAt(String time) {
    return 'Check-in from $time';
  }

  @override
  String get visitCodeAfterCheckIn =>
      'You get your access code one hour before the start, here and by email. Once you enter it at the door, you check in.';

  @override
  String get visitCheckInTitle => 'Check in';

  @override
  String get visitCheckInHint => 'Tell us briefly whether everything in the cube is fine.';

  @override
  String get visitCheckIn => 'Check in';

  @override
  String get visitCheckOutTitle => 'Check out';

  @override
  String get visitCheckOutHint => 'Done? Check out and tell us whether you\'re leaving the cube in good order.';

  @override
  String get visitCheckOut => 'Check out';

  @override
  String visitCheckedInAt(String time) {
    return 'Checked in at $time';
  }

  @override
  String visitCheckedOutAt(String time) {
    return 'Checked out at $time';
  }

  @override
  String get visitNotCheckedIn => 'Not checked in';

  @override
  String get visitDetailCheckedIn => 'Checked in';

  @override
  String get visitDetailCheckedOut => 'Checked out';

  @override
  String get visitReportQuestion => 'Is everything fine in the cube?';

  @override
  String get visitFine => 'All fine';

  @override
  String get visitFineHint => 'Clean, nothing broken, everything there.';

  @override
  String get visitProblem => 'Report a problem';

  @override
  String get visitProblemHint => 'Something is broken, dirty or missing.';

  @override
  String get visitDescription => 'What\'s wrong?';

  @override
  String get visitDescriptionHint => 'e.g. The lamp above the mirror doesn\'t work.';

  @override
  String get visitDescriptionRequired => 'Please describe the problem.';

  @override
  String visitPhotos(int count, int max) {
    return 'Photos ($count of $max)';
  }

  @override
  String get visitPhotosHint => 'Photos help us fix the problem quickly.';

  @override
  String get visitAddPhoto => 'Add photo';

  @override
  String get visitTakePhoto => 'Take photo';

  @override
  String get visitChoosePhoto => 'From the library';

  @override
  String visitRemovePhoto(int index) {
    return 'Remove photo $index';
  }

  @override
  String get visitChooseCondition => 'Please choose whether everything is fine.';

  @override
  String get settingsIncidents => 'Reports';

  @override
  String get settingsIncidentsHint => 'Problems customers report when checking in and out';

  @override
  String settingsIncidentsOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count open reports',
      one: '1 open report',
      zero: 'No open reports',
    );
    return '$_temp0';
  }

  @override
  String get incidentsLoading => 'Loading reports …';

  @override
  String get incidentsEmpty => 'No reports.';

  @override
  String get incidentsFilterAll => 'All';

  @override
  String get incidentStatusOpen => 'Open';

  @override
  String get incidentStatusInProgress => 'In progress';

  @override
  String get incidentStatusResolved => 'Resolved';

  @override
  String incidentTitle(int id) {
    return 'Report #$id';
  }

  @override
  String get incidentAtCheckIn => 'At check-in';

  @override
  String get incidentAtCheckOut => 'At check-out';

  @override
  String incidentPhotoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos',
      one: '1 photo',
      zero: 'No photos',
    );
    return '$_temp0';
  }

  @override
  String incidentPhoto(int index) {
    return 'Photo $index';
  }

  @override
  String get incidentReportedAt => 'Reported on';

  @override
  String get incidentResolvedAt => 'Resolved on';

  @override
  String get incidentCustomer => 'Reported by';

  @override
  String get incidentBooking => 'Booking';

  @override
  String get incidentPrevious => 'Previous booking in the cube';

  @override
  String get incidentPreviousHint => 'Who used the cube last.';

  @override
  String get incidentPreviousNone => 'No previous booking.';

  @override
  String incidentPreviousCheckedOut(String time) {
    return 'Checked out at $time';
  }

  @override
  String get incidentPreviousNotCheckedOut => 'Not checked out';

  @override
  String get incidentHandling => 'Handling';

  @override
  String get incidentStatus => 'Status';

  @override
  String get incidentNote => 'Note (internal)';

  @override
  String get incidentSave => 'Save';

  @override
  String get incidentSaved => 'Report saved';

  @override
  String get incidentOpenBooking => 'Open booking';

  @override
  String get reminderStartTitle => '🎶 Almost time';

  @override
  String reminderStartBody(String studio, String start) {
    return 'Your session at $studio starts at $start. Enter your code at the door and check in. Have fun playing!';
  }

  @override
  String reminderEndTitle(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutes left',
      one: '1 minute left',
    );
    return '$_temp0';
  }

  @override
  String reminderEndBody(String studio, String end) {
    return 'Your session at $studio ends at $end. Time for the last take, then please check out. 🎤';
  }

  @override
  String get reminderStudioFallback => 'Cube';

  @override
  String get reminderChannelName => 'Booking reminders';

  @override
  String get reminderChannelDescription => 'Before the start and before the end of your bookings';

  @override
  String get settingsReminders => 'Reminders';

  @override
  String settingsRemindersHint(int start, String end) {
    return '$start min before the start and $end min before the end of your bookings';
  }

  @override
  String get settingsRemindersDenied => 'Notifications are turned off for bcube. Allow them in the system settings.';

  @override
  String get registerReadPrivacy => 'Read the privacy policy';

  @override
  String get registerConfirmAdult => 'I am at least 18 years old.';

  @override
  String get registerAdultRequired => 'Please confirm that you are at least 18 years old.';

  @override
  String get termsUpdateTitle => 'Terms of use';

  @override
  String get termsUpdateSubtitle =>
      'Please agree to our current terms and conditions and privacy policy to keep using bcube.';

  @override
  String get termsUpdateAccept => 'Agree';

  @override
  String studioCapacity(int count) {
    return 'Up to $count people';
  }

  @override
  String studioSize(int sqm) {
    return '$sqm m²';
  }

  @override
  String get studioEquipment => 'Equipment';

  @override
  String get studioHouseRules => 'House rules';

  @override
  String get studioAccessAdmin => 'Access';

  @override
  String get studioAccessAdminHint =>
      'Only visible to admins. Customers see the access details with a confirmed booking.';

  @override
  String get bookingAccessInstructions => 'How to get in';

  @override
  String get adminStudioRoom => 'Room & equipment';

  @override
  String get adminStudioCapacity => 'People (max.)';

  @override
  String get adminStudioSize => 'Size in m²';

  @override
  String get adminStudioEquipment => 'Equipment';

  @override
  String adminStudioEquipmentHint(int max) {
    return 'At most $max entries, in the order shown.';
  }

  @override
  String get adminStudioEquipmentCategory => 'Category';

  @override
  String get adminStudioEquipmentName => 'Name';

  @override
  String get adminStudioEquipmentUp => 'Move up';

  @override
  String get adminStudioEquipmentRemove => 'Remove';

  @override
  String get adminStudioEquipmentAdd => 'Add entry';

  @override
  String get adminStudioHouseRules => 'House rules (optional)';

  @override
  String get adminStudioAccessInstructions => 'Access (optional)';

  @override
  String get adminStudioAccessInstructionsHint =>
      'Entrance, floor, key box: customers only see this with a confirmed booking.';

  @override
  String validationNumberRange(int min, int max) {
    return 'Please enter a number from $min to $max.';
  }

  @override
  String get settingsPaymentMethods => 'Payment methods';

  @override
  String get settingsPaymentMethodsHint => 'View and remove saved cards';

  @override
  String get settingsLocks => 'Locks';

  @override
  String get settingsLocksHint => 'Status, battery and codes of the Nuki locks';

  @override
  String get settingsAudit => 'Log';

  @override
  String get settingsAuditHint => 'What admins changed';

  @override
  String get settingsEmailReminders => 'Email reminder';

  @override
  String get settingsEmailRemindersHint => 'An email the day before your booking, if you booked earlier than that.';

  @override
  String get paymentMethodsLoading => 'Loading cards…';

  @override
  String get paymentMethodsEmpty => 'No saved cards. When paying, you can save a card for next time.';

  @override
  String paymentMethodsValidUntil(String expiry) {
    return 'Valid until $expiry';
  }

  @override
  String get paymentMethodsHint => 'Your cards are stored by our payment provider Stripe, not by bcube.';

  @override
  String get paymentMethodsRemove => 'Remove';

  @override
  String get paymentMethodsRemoveTitle => 'Remove card';

  @override
  String paymentMethodsRemoveMessage(String card) {
    return '$card will be removed from your account. You can save it again with your next payment.';
  }

  @override
  String get locksLoading => 'Loading locks…';

  @override
  String get locksMockMode =>
      'Nuki test mode active: no real codes are sent, status and battery are unknown. Turn it off before launch (NUKI_MOCK_ENABLED=false).';

  @override
  String get locksNukiUnreachable => 'Nuki can\'t be reached right now. Only our own data is shown.';

  @override
  String get locksEmpty => 'No locks.';

  @override
  String get locksUnknown => 'Nuki doesn\'t know this lock – check the smartlock ID of the cube';

  @override
  String get locksOffline => 'Offline – new codes don\'t reach the lock';

  @override
  String get locksBatteryLow => 'Battery almost empty';

  @override
  String locksFailedRemovals(int count) {
    return '$count code(s) couldn\'t be removed – check in the Nuki app';
  }

  @override
  String get locksNoCube => 'Not assigned to a cube';

  @override
  String get locksOpenRemotely => 'Open the door remotely';

  @override
  String get locksOpenTitle => 'Open the door now?';

  @override
  String get locksOpenReason => 'Why? (kept in the audit log)';

  @override
  String get locksOpenReasonHint => 'e.g. code does not work, booking #42';

  @override
  String get locksOpenNow => 'Open now';

  @override
  String get locksOnline => 'Online';

  @override
  String get locksOfflineShort => 'Offline';

  @override
  String locksBattery(int percent) {
    return 'Battery $percent %';
  }

  @override
  String get locksBatteryCritical => 'Battery critical';

  @override
  String get locksBatteryOk => 'Battery ok';

  @override
  String get locksDoorOpen => 'Door open';

  @override
  String get locksDoorClosed => 'Door closed';

  @override
  String locksActiveCodes(int count) {
    return '$count active codes';
  }

  @override
  String locksPendingRemovals(int count) {
    return '$count being removed';
  }

  @override
  String locksFallbackName(int id) {
    return 'Lock $id';
  }

  @override
  String get locksCubeInactive => 'not bookable';

  @override
  String get auditLoading => 'Loading log…';

  @override
  String get auditEmpty => 'No entries yet.';

  @override
  String auditDeletedActor(int id) {
    return 'Account #$id (deleted)';
  }

  @override
  String get auditSystem => 'System';

  @override
  String get settingsNotifications => 'Notifications';

  @override
  String get settingsNotificationsHint => 'Reminders before your bookings';

  @override
  String get notificationsInfo =>
      'You always get booking confirmations, door codes, invoices and cancellations by email.';

  @override
  String get settingsSectionAdmin => 'Administration';

  @override
  String get logoutConfirmMessage => 'You\'ll be signed out on every device you\'re signed in on.';

  @override
  String get profileAddress => 'Address';

  @override
  String get addressStreet => 'Street and number';

  @override
  String get addressPlz => 'Postcode';

  @override
  String get addressCity => 'City';

  @override
  String get addressCountry => 'Country';

  @override
  String get validationStreet => 'Street and number are required.';

  @override
  String get validationPlzRequired => 'Postcode is required.';

  @override
  String get validationCity => 'City is required.';

  @override
  String get validationCountry => 'Country is required.';

  @override
  String studioEquipmentCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count items', one: '1 item');
    return '$_temp0';
  }

  @override
  String get settingsPersonal => 'Personal details';

  @override
  String get settingsAddressMissing => 'No address yet';

  @override
  String get settingsPasswordHint => 'New password with a code by email';

  @override
  String get profileAddressHint => 'Printed on your invoices.';

  @override
  String get logoutDone => 'Signed out.';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get languageSystem => 'System language';

  @override
  String get languageGerman => 'Deutsch';

  @override
  String get languageEnglish => 'English';

  @override
  String get loginWithApple => 'Sign in with Apple';

  @override
  String get appleErrorGeneric => 'Signing in with Apple failed.';

  @override
  String get profileAppleHint => 'First name, last name and email come from your Apple ID and can\'t be changed here.';

  @override
  String get adminUserApple => 'Apple';

  @override
  String get verifyEmailTitle => 'Confirm your email address';

  @override
  String verifyEmailSubtitle(String email) {
    return 'We sent a 6-digit code to $email. Enter it here to confirm the address.';
  }

  @override
  String get verifyEmailConfirm => 'Confirm';

  @override
  String get verifyEmailBackToLogin => 'Back to sign-in';

  @override
  String get verifyEmailChangeTitle => 'Confirm your new email address';

  @override
  String get verifyEmailChangeDone => 'Your new email address is confirmed.';

  @override
  String get verifyEmailSpamHint => 'No email? Check your spam folder. The code is valid for 15 minutes.';

  @override
  String get verifyEmailDone => 'Your email address is confirmed. Welcome to bcube!';

  @override
  String get myCubeTitle => 'My Cube';

  @override
  String get myCubeSettingsHint => 'Your light in the cube: brightness, colour, scene.';

  @override
  String get myCubeSaved => 'Your light profile is saved, in the app and on the web.';

  @override
  String get myCubePreview => 'Light preview';

  @override
  String get myCubeOff => 'Light off';

  @override
  String myCubeBrightness(int percent) {
    return 'Brightness $percent %';
  }

  @override
  String get myCubeNote =>
      'No studio is connected yet: your profile is saved and will be applied when you walk in later.';

  @override
  String get myCubeModeWhite => 'White';

  @override
  String get myCubeModeColor => 'Colour';

  @override
  String get myCubeModeScene => 'Scene';

  @override
  String myCubeColorTem(int kelvin) {
    return 'Colour temperature $kelvin K';
  }

  @override
  String get myCubeSceneSunset => 'Sunset';

  @override
  String get myCubeSceneOcean => 'Ocean';

  @override
  String get myCubeSceneForest => 'Forest';

  @override
  String get myCubeSceneCampfire => 'Campfire';

  @override
  String get myCubeSave => 'Save';

  @override
  String get offlineCheckInSaved =>
      'Checked in, even without signal. Your code is here; the report goes out once you have signal again. Have fun! 🎶';

  @override
  String get offlineCheckOutSaved =>
      'Checked out, even without signal. We send it once you have signal again. Thanks and see you soon! 🎵';

  @override
  String get offlinePendingNote => 'Not sent yet: we do it automatically once you have signal again.';

  @override
  String get offlinePassTitle => 'No signal? No problem.';

  @override
  String get offlinePassHint =>
      'Your booking is saved on your phone. Checking in and seeing the door code work offline too.';

  @override
  String offlineTodayBanner(String studio, String time) {
    return '$studio, $time: your access is on your phone, even without signal.';
  }

  @override
  String get settingsAbout => 'About bcube';

  @override
  String get accessCodePendingTitle => 'Your door code is being created';

  @override
  String get accessCodePendingBody =>
      'The door lock was briefly unreachable. We keep trying automatically and our team knows about it. Pull down to reload in a few minutes. If you cannot get in on site, call the number on the sign at the door.';
}
