import 'package:app/app/localization.dart';
import 'package:app/core/network/api_envelope.dart';
import 'package:app/core/network/api_exception.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:app/l10n/app_localizations_de.dart';
import 'package:app/shared/validation/validators.dart';
import 'package:app/shared/widgets/async_value_view.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final AppLocalizations l10n = AppLocalizationsDe();

  group('Validators', () {
    test('email', () {
      final validate = Validators.email(l10n);
      expect(validate(' max@bcube.at '), isNull);
      expect(validate('max@bcube'), l10n.validationEmail);
      expect(validate(null), l10n.validationEmail);
    });

    test('phone: digits with + and separators, at least 6 digits', () {
      final validate = Validators.phone(l10n);
      for (final ok in ['+43 660 1234567', '0660/1234567', '(01) 234-567']) {
        expect(validate(ok), isNull, reason: ok);
      }
      for (final bad in ['', '12345', 'abc123456', '++43 660 123']) {
        expect(validate(bad), l10n.validationPhone, reason: bad);
      }
    });

    test('new password: at least 8 characters, like the backend', () {
      expect(Validators.newPassword(l10n)('1234567'), l10n.validationPasswordLength);
      expect(Validators.newPassword(l10n)('12345678'), isNull);
    });

    test('matches compares with the current value of the other field', () {
      var other = 'a';
      final validate = Validators.matches(() => other, 'mismatch');
      expect(validate('a'), isNull);
      other = 'b';
      expect(validate('a'), 'mismatch');
    });

    test('required trims unless told not to', () {
      expect(Validators.required('Pflichtfeld')('  '), 'Pflichtfeld');
      expect(Validators.required('Pflichtfeld')('x'), isNull);
      expect(Validators.required('Pflichtfeld', trim: false)('  '), isNull);
      expect(Validators.required('Pflichtfeld', trim: false)(''), 'Pflichtfeld');
    });
  });

  group('fetchAllPages', () {
    test('stops at the last page and keeps order', () async {
      final requested = <int>[];
      final all = await fetchAllPages<int>((page, size) async {
        requested.add(page);
        return PageResponse(content: [page * 10, page * 10 + 1], totalPages: 3);
      }, pageSize: 2);
      expect(requested, [0, 1, 2]);
      expect(all, [0, 1, 10, 11, 20, 21]);
    });

    test('honours last=true and stops on an empty page', () async {
      expect(
        await fetchAllPages<int>((page, _) async => PageResponse(content: [page], totalPages: 99, last: page == 1)),
        [0, 1],
      );
      expect(await fetchAllPages<int>((_, _) async => const PageResponse(content: [], totalPages: 5)), isEmpty);
    });

    test('never loops forever', () async {
      var calls = 0;
      await fetchAllPages<int>((page, _) async {
        calls++;
        return PageResponse(content: [page], totalPages: 1000000);
      }, maxPages: 5);
      expect(calls, 5);
    });
  });

  test('asJsonList decodes objects and rejects non-lists', () {
    expect(
      asJsonList([
        {'id': 1},
        {'id': 2},
      ], (json) => json['id']),
      [1, 2],
    );
    expect(() => asJsonList({'id': 1}, (json) => json), throwsFormatException);
  });

  group('AsyncValueView', () {
    Future<void> pump(WidgetTester tester, AsyncValue<String> value, {VoidCallback? onRetry}) {
      return tester.pumpWidget(
        MaterialApp(
          locale: appLocale,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: AsyncValueView<String>(value: value, onRetry: onRetry, data: (data) => Text('data: $data')),
          ),
        ),
      );
    }

    testWidgets('data', (tester) async {
      await pump(tester, const AsyncData('ok'));
      expect(find.text('data: ok'), findsOneWidget);
    });

    testWidgets('loading', (tester) async {
      await pump(tester, const AsyncLoading());
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text(l10n.loading), findsOneWidget);
    });

    testWidgets('error shows the backend message and retries', (tester) async {
      var retries = 0;
      await pump(
        tester,
        const AsyncError(ApiException(ApiErrorKind.conflict, serverMessage: 'Studio belegt'), StackTrace.empty),
        onRetry: () => retries++,
      );
      expect(find.text('Studio belegt'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel(l10n.retry));
      expect(retries, 1);
    });
  });
}
