import 'package:app/features/bookings/application/offline_access.dart';

import 'dart:convert';
import 'dart:typed_data';

import 'package:app/core/rules/rules.dart';
import 'package:app/core/admin/admin_studio_repository.dart';
import 'package:app/core/admin/admin_user_repository.dart';
import 'package:app/core/admin/admin_incident_repository.dart';
import 'package:app/core/admin/admin_voucher_repository.dart';
import 'package:app/features/admin/studios/application/studio_image_picker.dart';
import 'package:app/core/bookings/booking_repository.dart';
import 'package:app/core/models/payment.dart';
import 'package:app/core/payments/payment_repository.dart';
import 'package:app/core/payments/payment_sheet.dart';
import 'package:app/features/map/application/map_providers.dart';
import 'package:app/features/payments/application/invoice_sharer.dart';
import 'package:app/features/studios/application/checkout_controller.dart';
import 'package:app/core/media/photo_picker.dart';
import 'package:app/core/notifications/local_notifications.dart';
import 'package:app/core/models/booking.dart';
import 'package:app/core/models/incident.dart';
import 'package:app/core/models/studio.dart';
import 'package:app/core/network/api_envelope.dart';
import 'package:app/core/studios/studio_repository.dart';
import 'package:app/core/time/calendar_date.dart';
import 'package:app/core/time/clock.dart';
import 'package:app/core/config/api_base_url.dart';
import 'package:app/core/models/user.dart';
import 'package:app/core/network/api_exception.dart';
import 'package:app/core/session/session.dart';
import 'package:app/core/session/session_storage.dart';
import 'package:app/core/users/user_repository.dart';
import 'package:app/features/auth/data/auth_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class InMemorySessionStorage implements SessionStorage {
  InMemorySessionStorage([this.session]);

  Session? session;

  @override
  Future<Session?> read() async => session;

  @override
  Future<void> write(Session value) async => session = value;

  @override
  Future<void> clear() async => session = null;
}

class MockUserRepository extends Mock implements UserRepository {}

class MockAuthRepository extends Mock implements AuthRepository {}

const testUser = User(
  id: 1,
  email: 'max@bcube.at',
  role: UserRole.user,
  firstName: 'Max',
  lastName: 'Muster',
  phone: '+43 660 1234567',
  street: 'Hauptstraße 1',
  plz: '1100',
  city: 'Wien',
  country: 'Österreich',
);
const testAdmin = User(
  id: 2,
  email: 'admin@bcube.at',
  role: UserRole.admin,
  firstName: 'Ada',
  lastName: 'Admin',
  phone: '+43 1 234567',
  street: 'Ringstraße 2',
  plz: '1010',
  city: 'Wien',
  country: 'Österreich',
);

/// What a first Google sign-in typically gives: no phone.
const googleUser = User(id: 3, email: 'gina@gmail.com', role: UserRole.user, firstName: 'Gina', lastName: 'Google');

const unauthorized = ApiException(ApiErrorKind.unauthorized, statusCode: 401);
const offline = ApiException(ApiErrorKind.network);

/// Provider overrides for a test app. `installed: false` simulates the first start after install.
Future<List<Override>> testOverrides({
  required InMemorySessionStorage storage,
  UserRepository? users,
  AuthRepository? auth,
  FakeStudioRepository? studios,
  FakeBookingRepository? bookings,
  FakePaymentRepository? payments,
  FakePaymentSheet? paymentSheet,
  FakeInvoiceSharer? invoiceSharer,
  PhotoPicker? photos,
  FakeLocalNotifications? notifications,
  MemoryOfflineAccessStore? offlineStore,
  FakeAdminUserRepository? adminUsers,
  FakeAdminVoucherRepository? adminVouchers,
  FakeAdminIncidentRepository? adminIncidents,
  FakeAdminStudioRepository? adminStudios,
  FakeStudioImagePicker? imagePicker,
  DateTime? now,
  BookingPolicy? bookingPolicy,
  StudioPolicy? studioPolicy,
  bool installed = true,
  String language = 'de',
}) async {
  // Tests run in German unless they pick another language (the test device itself is English).
  SharedPreferences.setMockInitialValues({if (installed) 'bcube.installed': true, 'bcube.language': language});
  final prefs = await SharedPreferences.getInstance();
  return [
    sharedPreferencesProvider.overrideWithValue(prefs),
    sessionStorageProvider.overrideWithValue(storage),
    userRepositoryProvider.overrideWithValue(users ?? MockUserRepository()),
    if (auth != null) authRepositoryProvider.overrideWithValue(auth),
    studioRepositoryProvider.overrideWithValue(studios ?? FakeStudioRepository()),
    bookingRepositoryProvider.overrideWithValue(bookings ?? FakeBookingRepository()),
    paymentRepositoryProvider.overrideWithValue(payments ?? FakePaymentRepository()),
    paymentSheetProvider.overrideWithValue(paymentSheet ?? FakePaymentSheet()),
    invoiceSharerProvider.overrideWithValue(invoiceSharer ?? FakeInvoiceSharer()),
    photoPickerProvider.overrideWithValue(photos ?? FakePhotoPicker()),
    localNotificationsProvider.overrideWithValue(notifications ?? FakeLocalNotifications()),
    offlineAccessStoreProvider.overrideWithValue(offlineStore ?? MemoryOfflineAccessStore()),
    adminUserRepositoryProvider.overrideWithValue(adminUsers ?? FakeAdminUserRepository()),
    adminVoucherRepositoryProvider.overrideWithValue(adminVouchers ?? FakeAdminVoucherRepository()),
    adminIncidentRepositoryProvider.overrideWithValue(adminIncidents ?? FakeAdminIncidentRepository()),
    if (adminStudios != null) adminStudioRepositoryProvider.overrideWithValue(adminStudios),
    studioImagePickerProvider.overrideWithValue(imagePicker ?? FakeStudioImagePicker()),
    // No real waiting between confirmation lookups.
    confirmationPollingProvider.overrideWithValue((interval: Duration.zero, attempts: 8)),
    if (now != null) clockProvider.overrideWithValue(() => now),
    // No map tiles from the network.
    mapTileLayerProvider.overrideWithValue(const SizedBox.shrink()),
    bookingPolicyProvider.overrideWithValue(AsyncData(bookingPolicy ?? testBookingPolicy)),
    studioPolicyProvider.overrideWithValue(AsyncData(studioPolicy ?? testStudioPolicy)),
  ];
}

/// The backend's default rules (application.properties of booking-service / studio-service).
const testBookingPolicy = BookingPolicy(
  slotMinutes: 15,
  defaultStart: 12 * 60,
  defaultEnd: 15 * 60,
  bookingHorizonMonths: 12,
  fullRefundHoursBefore: 48,
  lateRefundPercent: 50,
  checkInOpensMinutesBefore: 15,
  checkOutGraceMinutes: 60,
  incidentMaxImages: 3,
  reminderMinutesBeforeStart: 60,
  reminderMinutesBeforeEnd: [30, 15, 5],
  bookingLeadMinutes: 60,
  paymentHoldMinutes: 15,
  breakMinutes: 15,
);
const testStudioPolicy = StudioPolicy(
  imageCount: 5,
  equipmentCategories: [(key: 'MICROPHONE', label: 'Mikrofone'), (key: 'MONITORING', label: 'Abhöre')],
);

/// Studios from a list, [pageSize] per page.
class FakeStudioRepository implements StudioRepository {
  FakeStudioRepository([List<Studio> studios = const [], this.pageSize = 10]) : studios = [...studios];

  final List<Studio> studios;
  final int pageSize;
  final List<int> requestedPages = [];

  @override
  Future<PageResponse<Studio>> getStudiosPage({required int page, int size = 10}) async {
    requestedPages.add(page);
    // Like studio-service: visitors get active cubes only.
    final visible = studios.where((studio) => studio.isActive).toList();
    final pages = (visible.length / pageSize).ceil();
    return PageResponse(
      content: visible.skip(page * pageSize).take(pageSize).toList(),
      totalPages: pages,
      last: page >= pages - 1,
    );
  }

  /// While set, getAllStudios fails (Riverpod retries failed providers by itself, so a
  /// one-shot error would not reach the screen).
  Exception? allError;

  @override
  Future<List<Studio>> getAllStudios() async {
    final error = allError;
    if (error != null) throw error;
    return studios.where((studio) => studio.isActive).toList();
  }

  @override
  Future<Studio> getStudio(int id) async =>
      studios.firstWhere((studio) => studio.id == id, orElse: () => throw const ApiException(ApiErrorKind.notFound));
}

/// The user's [existing] bookings (list, details, cancel) and occupied slots per studio;
/// createBooking answers with [createAnswer] (or throws [createError]) and records the request. getBooking answers the created booking with the next status of
/// [statuses] (the last one repeats), as the backend does while Stripe's webhook arrives.
class FakeBookingRepository implements BookingRepository {
  FakeBookingRepository({
    this.slots = const {},
    this.createAnswer,
    this.createError,
    this.statuses = const [BookingStatus.confirmed],
    List<Booking> existing = const [],
    this.cancelError,
  }) : existing = [...existing];

  /// The user's bookings in the order the backend lists them; cancelling marks one cancelled.
  final List<Booking> existing;
  Exception? cancelError;

  final Map<int, List<BookedSlot>> slots;
  Booking Function(Studio studio, CalendarDate date, int start, int end)? createAnswer;
  Exception? createError;
  final List<({int studioId, CalendarDate date, int start, int end})> created = [];
  final List<int> cancelled = [];
  final List<String?> voucherCodes = [];
  final List<BookingStatus> statuses;
  final List<int> lookedUp = [];
  Booking? _last;

  @override
  Future<List<BookedSlot>> getBookedSlots(int studioId) async => slots[studioId] ?? const [];

  @override
  Future<({Booking booking, String message})> createBooking({
    required User user,
    required Studio studio,
    required CalendarDate date,
    required int startMinutes,
    required int endMinutes,
    String? voucherCode,
  }) async {
    created.add((studioId: studio.id, date: date, start: startMinutes, end: endMinutes));
    voucherCodes.add(voucherCode);
    final error = createError;
    if (error != null) throw error;
    final booking =
        createAnswer?.call(studio, date, startMinutes, endMinutes) ??
        Booking(
          id: 99,
          studio: studio,
          date: date,
          start: date.atMinutes(startMinutes),
          end: date.atMinutes(endMinutes),
          status: BookingStatus.confirmed,
        );
    _last = booking;
    return (booking: booking, message: '${studio.name} erfolgreich gebucht');
  }

  @override
  Future<PageResponse<Booking>> getUserBookingsPage({
    required int userId,
    required int page,
    int size = 10,
    int? studioId,
  }) async {
    final matching = [
      for (final booking in existing)
        if (studioId == null || booking.studio?.id == studioId) booking,
    ];
    final start = page * size;
    final end = (start + size).clamp(0, matching.length);
    return PageResponse(
      content: start < matching.length ? matching.sublist(start, end) : const [],
      totalPages: (matching.length / size).ceil(),
    );
  }

  @override
  Future<List<Booking>> getAllUserBookings(int userId) async => [...existing];

  @override
  Future<PageResponse<Booking>> getAllBookingsPage({
    required int page,
    int size = 10,
    int? userId,
    int? studioId,
  }) async {
    final matching = [
      for (final booking in existing)
        if ((userId == null || booking.user?.id == userId) && (studioId == null || booking.studio?.id == studioId))
          booking,
    ];
    final start = page * size;
    final end = (start + size).clamp(0, matching.length);
    return PageResponse(
      content: start < matching.length ? matching.sublist(start, end) : const [],
      totalPages: (matching.length / size).ceil(),
    );
  }

  @override
  Future<List<Booking>> getEveryBooking() async => [...existing];

  /// What the visit gate is told to show.
  DueVisit? dueVisit;

  @override
  Future<DueVisit?> getDueVisit() async => dueVisit;

  @override
  Future<Booking> getBooking(int id) async {
    for (final booking in existing) {
      if (booking.id == id) return booking;
    }
    final booking = _last;
    if (booking == null || booking.id != id) throw const ApiException(ApiErrorKind.notFound);
    final status = statuses[lookedUp.length < statuses.length ? lookedUp.length : statuses.length - 1];
    lookedUp.add(id);
    return Booking(
      id: booking.id,
      studio: booking.studio,
      date: booking.date,
      start: booking.start,
      end: booking.end,
      status: status,
    );
  }

  /// The check-ins / check-outs sent, in order, and an error to answer them with.
  final List<({int id, bool checkOut, ConditionReport report})> visits = [];
  Exception? visitError;

  /// The door code handed out with the check-in.
  String accessCodeAfterCheckIn = '482913';

  @override
  Future<({Booking booking, String message})> checkIn(int id, ConditionReport report) => _visit(id, report, false);

  @override
  Future<({Booking booking, String message})> checkOut(int id, ConditionReport report) => _visit(id, report, true);

  /// Visits recorded without signal and sent later, with their JSON (incl. `reportedAt`).
  final List<({int id, bool checkOut, Map<String, Object?> report})> storedVisits = [];

  @override
  Future<({Booking booking, String message})> sendStoredVisit(
    int id, {
    required bool checkOut,
    required Map<String, Object?> report,
  }) async {
    storedVisits.add((id: id, checkOut: checkOut, report: report));
    final error = visitError;
    if (error != null) throw error;
    return _visit(id, const ConditionReport.fine(), checkOut);
  }

  Future<({Booking booking, String message})> _visit(int id, ConditionReport report, bool checkOut) async {
    visits.add((id: id, checkOut: checkOut, report: report));
    final error = visitError;
    if (error != null) throw error;
    final index = existing.indexWhere((booking) => booking.id == id);
    if (index < 0) throw const ApiException(ApiErrorKind.notFound);
    final booking = existing[index];
    final updated = checkOut
        ? booking.copyWith(checkedOutAt: booking.end, status: BookingStatus.done)
        : booking.copyWith(checkedInAt: booking.start, accessCode: accessCodeAfterCheckIn);
    existing[index] = updated;
    return (
      booking: updated,
      message: checkOut ? 'Ausgecheckt. Viel Spaß im Cube!' : 'Eingecheckt. Viel Spaß im Cube!',
    );
  }

  @override
  Future<String> cancelBooking(int id) async {
    cancelled.add(id);
    final error = cancelError;
    if (error != null) throw error;
    final index = existing.indexWhere((booking) => booking.id == id);
    if (index >= 0) existing[index] = existing[index].withStatus(BookingStatus.cancelled);
    return 'Buchung storniert';
  }
}

/// Payment-service fake: vouchers, a fixed voucher check, payments in pages, invoices.
class FakePaymentRepository implements PaymentRepository {
  FakePaymentRepository({
    this.vouchers = const [],
    this.preview,
    this.validateError,
    this.payments = const [],
    this.pageSize = 10,
    this.invoiceError,
    Map<int, Payment> byBooking = const {},
  }) : byBooking = {...byBooking};

  /// The payment of each booking id ([getPaymentForBooking]); admin refunds update it.
  final Map<int, Payment> byBooking;

  /// Admin refunds as (booking id, percent).
  final List<(int, int)> refunds = [];

  @override
  Future<Payment> refund(int bookingId, int percent) async {
    refunds.add((bookingId, percent));
    final old = byBooking[bookingId]!;
    final already = old.refundedAmountCents ?? 0;
    final total = already + ((old.finalAmountCents * percent) / 100).round().clamp(0, old.finalAmountCents - already);
    return byBooking[bookingId] = Payment(
      id: old.id,
      bookingId: old.bookingId,
      status: total >= old.finalAmountCents ? PaymentStatus.refunded : PaymentStatus.partiallyRefunded,
      finalAmountCents: old.finalAmountCents,
      refundedAmountCents: total,
      studioName: old.studioName,
      bookingDate: old.bookingDate,
      invoiceNumber: old.invoiceNumber,
    );
  }

  final List<Voucher> vouchers;
  VoucherPreview? Function(String code)? preview;
  Exception? validateError;
  final List<Payment> payments;
  final int pageSize;
  Exception? invoiceError;

  final List<({String code, int rate, int minutes})> validated = [];
  final List<int> cardChecks = [];
  final List<int> invoices = [];

  @override
  Future<List<Voucher>> getAvailableVouchers(int userId) async => vouchers;

  @override
  Future<VoucherPreview> validateVoucher({
    required String code,
    required int userId,
    required int hourlyRateCents,
    required int minutes,
  }) async {
    validated.add((code: code, rate: hourlyRateCents, minutes: minutes));
    final error = validateError;
    if (error != null) throw error;
    final answer = preview?.call(code);
    if (answer == null) {
      throw const ApiException(ApiErrorKind.badRequest, serverMessage: 'Gutschein ungültig');
    }
    return answer;
  }

  @override
  Future<void> confirmCardVerification(int bookingId) async => cardChecks.add(bookingId);

  /// Bookings whose payment was checked at Stripe while waiting for the confirmation.
  final List<int> syncs = [];

  @override
  Future<void> syncWithStripe(int bookingId) async => syncs.add(bookingId);

  /// Saved cards in the sheet ([walletSession]) and in the settings.
  WalletCustomer? wallet;
  List<SavedCard> savedCards = [];
  final List<int> walletSessions = [];

  @override
  Future<WalletCustomer?> walletSession(int bookingId) async {
    walletSessions.add(bookingId);
    return wallet;
  }

  @override
  Future<List<SavedCard>> getSavedCards() async => savedCards;

  @override
  Future<void> removeSavedCard(String paymentMethodId) async => savedCards = [
    for (final card in savedCards)
      if (card.id != paymentMethodId) card,
  ];

  /// Whose history was asked for, in order.
  final List<int> requestedUserIds = [];

  @override
  Future<PageResponse<Payment>> getPaymentsPage({required int userId, required int page, int size = 10}) async {
    requestedUserIds.add(userId);
    final start = page * pageSize;
    final end = (start + pageSize).clamp(0, payments.length);
    return PageResponse(
      content: start < payments.length ? payments.sublist(start, end) : const [],
      totalPages: (payments.length / pageSize).ceil(),
    );
  }

  @override
  Future<Payment?> getPaymentForBooking(int bookingId) async => byBooking[bookingId];

  @override
  Future<Uint8List> downloadInvoice(int paymentId) async {
    invoices.add(paymentId);
    final error = invoiceError;
    if (error != null) throw error;
    return Uint8List.fromList('%PDF-$paymentId'.codeUnits);
  }

  final List<(int, int)> creditNotes = [];

  @override
  Future<Uint8List> downloadCreditNote(int paymentId, int creditNoteId) async {
    creditNotes.add((paymentId, creditNoteId));
    return Uint8List.fromList('%PDF-GS-$creditNoteId'.codeUnits);
  }
}

/// Stripe's sheet, scripted: each present() takes the next of [results] (the last repeats). A
/// [PaymentSheetException] in the list is thrown.
class FakePaymentSheet implements PaymentSheet {
  FakePaymentSheet([this.results = const [PaymentSheetResult.canceled]]);

  final List<Object> results;
  final List<({String secret, bool setupOnly, WalletCustomer? customer, User? user})> presented = [];

  @override
  Future<PaymentSheetResult> present({
    required String clientSecret,
    required bool setupOnly,
    WalletCustomer? customer,
    User? user,
  }) async {
    final result = results[presented.length < results.length ? presented.length : results.length - 1];
    presented.add((secret: clientSecret, setupOnly: setupOnly, customer: customer, user: user));
    if (result is PaymentSheetException) throw result;
    return result as PaymentSheetResult;
  }
}

class FakeInvoiceSharer implements InvoiceSharer {
  final List<({String fileName, Uint8List pdf})> shared = [];

  @override
  Future<void> share(Uint8List pdf, {required String fileName, Rect? origin}) async =>
      shared.add((fileName: fileName, pdf: pdf));
}

/// `/api/admin/users`: users in a list, [pageSize] per page; updates and deletions are applied
/// to the list (unless [deleteError] / [updateError] is set).
class FakeAdminUserRepository implements AdminUserRepository {
  FakeAdminUserRepository([List<User> users = const [], this.pageSize = 10]) : users = [...users];

  final List<User> users;
  final int pageSize;
  Exception? deleteError;
  Exception? updateError;
  final List<int> deleted = [];
  final List<({int id, bool isAdmin})> updated = [];

  @override
  Future<PageResponse<User>> getUsersPage({required int page, int size = 10}) async {
    final start = page * pageSize;
    final end = (start + pageSize).clamp(0, users.length);
    return PageResponse(
      content: start < users.length ? users.sublist(start, end) : const [],
      totalPages: (users.length / pageSize).ceil(),
    );
  }

  @override
  Future<PageResponse<UserName>> getUserNamesPage({required int page, int size = 50}) async => PageResponse(
    content: page == 0
        ? [for (final user in users) UserName(id: user.id, firstName: user.firstName, lastName: user.lastName)]
        : const [],
    totalPages: 1,
  );

  @override
  Future<User> updateUser(
    User user, {
    required String firstName,
    required String lastName,
    required String email,
    required String phone,
    required bool isAdmin,
  }) async {
    final error = updateError;
    if (error != null) throw error;
    updated.add((id: user.id, isAdmin: isAdmin));
    final saved = user.copyWith(
      firstName: firstName,
      lastName: lastName,
      email: email,
      phone: phone,
      role: isAdmin ? UserRole.admin : UserRole.user,
    );
    users[users.indexWhere((candidate) => candidate.id == user.id)] = saved;
    return saved;
  }

  @override
  Future<void> deleteUser(int id) async {
    final error = deleteError;
    if (error != null) throw error;
    deleted.add(id);
    users.removeWhere((user) => user.id == id);
  }
}

/// `/api/admin/payments/vouchers`: vouchers in a list, newest first; created ones are added
/// in front, deactivated ones flagged.
class FakeAdminVoucherRepository implements AdminVoucherRepository {
  FakeAdminVoucherRepository([List<Voucher> vouchers = const []]) : vouchers = [...vouchers];

  final List<Voucher> vouchers;
  Exception? createError;
  final List<Map<String, Object?>> created = [];
  final List<int> deactivated = [];

  @override
  Future<PageResponse<Voucher>> getVouchersPage({required int page, int size = 20}) async =>
      PageResponse(content: page == 0 ? [...vouchers] : const [], totalPages: 1);

  @override
  Future<Voucher> createVoucher({
    required String code,
    required String name,
    required VoucherDiscount discount,
    required int maxRedemptionsPerUser,
    int? maxRedemptionsTotal,
    DateTime? expiresAt,
    required bool requiresCardVerification,
  }) async {
    final error = createError;
    if (error != null) throw error;
    created.add({
      'code': code,
      'name': name,
      'discountType': discount.type,
      ...discount.json,
      'maxRedemptionsPerUser': maxRedemptionsPerUser,
      'maxRedemptionsTotal': maxRedemptionsTotal,
      'expiresAt': expiresAt,
      'requiresCardVerification': requiresCardVerification,
    });
    final voucher = Voucher(
      id: 100 + created.length,
      code: code.trim().toUpperCase(),
      name: name,
      discountType: discount.type,
      discountPercentage: discount is PercentageDiscount ? discount.percent : null,
      discountAmountCents: discount is FixedAmountDiscount ? discount.cents : null,
      discountHours: discount is FreeHoursDiscount ? discount.hours : null,
      maxRedemptionsPerUser: maxRedemptionsPerUser,
      maxRedemptionsTotal: maxRedemptionsTotal,
      expiresAt: expiresAt,
      requiresCardVerification: requiresCardVerification,
    );
    vouchers.insert(0, voucher);
    return voucher;
  }

  @override
  Future<Voucher> deactivate(int id) async {
    deactivated.add(id);
    final index = vouchers.indexWhere((voucher) => voucher.id == id);
    final old = vouchers[index];
    return vouchers[index] = Voucher(
      id: old.id,
      code: old.code,
      name: old.name,
      discountType: old.discountType,
      discountPercentage: old.discountPercentage,
      discountAmountCents: old.discountAmountCents,
      discountHours: old.discountHours,
      maxRedemptionsPerUser: old.maxRedemptionsPerUser,
      maxRedemptionsTotal: old.maxRedemptionsTotal,
      expiresAt: old.expiresAt,
      requiresCardVerification: old.requiresCardVerification,
      active: false,
    );
  }
}

/// A valid 1×1 PNG, so picked images can be shown.
final testPng = Uint8List.fromList(
  base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg=='),
);

/// Hands out [testPng] images, as many as asked for (or [count] when set).
class FakeStudioImagePicker implements StudioImagePicker {
  FakeStudioImagePicker([this.count]);

  final int? count;
  final List<int> limits = [];

  @override
  Future<List<Uint8List>> pick({required int limit}) async {
    limits.add(limit);
    return List.filled(count ?? limit, testPng);
  }
}

/// `/api/admin/studios` against a [FakeStudioRepository], so lists show the changes.
class FakeAdminStudioRepository implements AdminStudioRepository {
  FakeAdminStudioRepository(this.studios);

  final FakeStudioRepository studios;
  Exception? deleteError;
  final List<({StudioDraft draft, int imageCount})> created = [];
  final List<({int id, StudioDraft draft, int? imageCount})> updated = [];
  final List<int> deleted = [];
  final List<String> downloaded = [];

  @override
  Future<PageResponse<Studio>> getStudiosPage({required int page, int size = 10}) async =>
      PageResponse(content: page == 0 ? [...studios.studios] : const [], totalPages: 1);

  Studio _apply(int id, StudioDraft draft, Studio? old) => (old ?? Studio(id: id, name: draft.name)).copyWith(
    smartlockId: draft.smartlockId,
    name: draft.name,
    description: draft.description,
    street: draft.street,
    plz: draft.plz,
    city: draft.city,
    country: draft.country,
    hourlyRateCents: draft.hourlyRateCents,
    latitude: draft.latitude ?? old?.latitude,
    longitude: draft.longitude ?? old?.longitude,
    isActive: draft.isActive ?? old?.isActive ?? true,
  );

  @override
  Future<Studio> createStudio(StudioDraft draft, List<Uint8List> images) async {
    created.add((draft: draft, imageCount: images.length));
    final studio = _apply(100 + created.length, draft, null);
    studios.studios.add(studio);
    return studio;
  }

  @override
  Future<Studio> updateStudio(int id, StudioDraft draft, {List<Uint8List>? images}) async {
    updated.add((id: id, draft: draft, imageCount: images?.length));
    final index = studios.studios.indexWhere((studio) => studio.id == id);
    return studios.studios[index] = _apply(id, draft, studios.studios[index]);
  }

  @override
  Future<void> deleteStudio(int id) async {
    final error = deleteError;
    if (error != null) throw error;
    deleted.add(id);
    studios.studios.removeWhere((studio) => studio.id == id);
  }

  @override
  Future<Uint8List> downloadImage(String url) async {
    downloaded.add(url);
    return testPng;
  }
}

/// Hands out a 1×1 PNG instead of opening the camera or the library.
class FakePhotoPicker implements PhotoPicker {
  final List<PhotoSource> sources = [];

  @override
  Future<List<Uint8List>> pick(PhotoSource source, {required int limit}) async {
    sources.add(source);
    return [png];
  }

  static final png = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
  );
}

class FakeAdminIncidentRepository implements AdminIncidentRepository {
  FakeAdminIncidentRepository([List<Incident> incidents = const []]) : incidents = [...incidents];

  final List<Incident> incidents;
  final List<({int id, IncidentStatus status, String? note})> updates = [];

  @override
  Future<PageResponse<Incident>> getIncidentsPage({required int page, int size = 20, IncidentStatus? status}) async {
    final matching = [
      for (final incident in incidents)
        if (status == null || incident.status == status) incident,
    ];
    return PageResponse(content: matching, totalPages: 1, totalElements: matching.length, number: page);
  }

  @override
  Future<Incident> getIncident(int id) async => incidents.firstWhere((incident) => incident.id == id);

  @override
  Future<Incident> updateIncident(int id, {required IncidentStatus status, String? adminNote}) async {
    updates.add((id: id, status: status, note: adminNote));
    final index = incidents.indexWhere((incident) => incident.id == id);
    final old = incidents[index];
    return incidents[index] = Incident(
      id: old.id,
      bookingId: old.bookingId,
      studioId: old.studioId,
      studioName: old.studioName,
      userId: old.userId,
      customerName: old.customerName,
      customerEmail: old.customerEmail,
      atCheckOut: old.atCheckOut,
      description: old.description,
      status: status,
      adminNote: adminNote,
      createdAt: old.createdAt,
      bookingStart: old.bookingStart,
      bookingEnd: old.bookingEnd,
      imageCount: old.imageCount,
      photos: old.photos,
      previousBooking: old.previousBooking,
    );
  }

  @override
  Future<int> getUnresolvedCount() async =>
      incidents.where((incident) => incident.status != IncidentStatus.resolved).length;
}

/// Records what would be scheduled on the phone.
class FakeLocalNotifications implements LocalNotifications {
  FakeLocalNotifications({this.grant = true});

  final bool grant;
  int permissionRequests = 0;
  List<ScheduledReminder> scheduled = const [];
  void Function(int bookingId)? onTap;

  @override
  Future<void> init({required void Function(int bookingId) onTap}) async => this.onTap = onTap;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return grant;
  }

  @override
  Future<void> replaceAll(List<ScheduledReminder> reminders) async => scheduled = reminders;
}

class MemoryOfflineAccessStore implements OfflineAccessStore {
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String? value) async => this.value = value;
}
