import '../../l10n/app_localizations.dart';
import 'api_exception.dart';

extension ApiErrorText on Object {
  /// User-facing text for any error: the backend's message when it sent one, otherwise the
  /// generic German text for the kind of failure.
  String describe(AppLocalizations l10n) {
    final error = this;
    if (error is! ApiException) return l10n.errorUnknown;
    final serverMessage = error.serverMessage;
    if (serverMessage != null) return serverMessage;
    return switch (error.kind) {
      ApiErrorKind.network => l10n.errorNetwork,
      ApiErrorKind.unauthorized => l10n.errorUnauthorized,
      ApiErrorKind.forbidden => l10n.errorForbidden,
      ApiErrorKind.notFound => l10n.errorNotFound,
      ApiErrorKind.conflict => l10n.errorConflict,
      ApiErrorKind.badRequest => l10n.errorBadRequest,
      ApiErrorKind.invalidInput => l10n.errorInvalidInput,
      ApiErrorKind.tooManyRequests => l10n.errorTooManyRequests,
      ApiErrorKind.server => l10n.errorServer,
      ApiErrorKind.decoding => l10n.errorDecoding,
      ApiErrorKind.unknown => l10n.errorUnknown,
    };
  }
}
