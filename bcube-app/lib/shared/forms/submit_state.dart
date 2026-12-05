import 'package:material_ui/material_ui.dart';

/// Loading + error state for a form's submit button. Use it in every form instead of
/// hand-written `_loading` / `_error` fields:
///
/// ```dart
/// class _MyFormState extends ConsumerState<MyForm> with SubmitState {
///   Future<void> _save() => runSubmit(() => ref.read(repo).save(...));
///   // build: BcubePrimaryButton(loading: submitting, ...), FormErrorText(submitError)
/// }
/// ```
mixin SubmitState<W extends StatefulWidget> on State<W> {
  bool submitting = false;

  /// The last failure (usually an ApiException); show it with FormErrorText.
  Object? submitError;

  /// Runs [action] unless one is already running. Returns true on success. Exceptions become
  /// [submitError]; Errors (bugs) are rethrown so they are not hidden behind a friendly message.
  Future<bool> runSubmit(Future<void> Function() action) async {
    if (submitting) return false;
    setState(() {
      submitting = true;
      submitError = null;
    });
    try {
      await action();
      return true;
    } on Exception catch (error) {
      if (mounted) setState(() => submitError = error);
      return false;
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }
}
