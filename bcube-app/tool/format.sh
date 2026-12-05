#!/usr/bin/env bash
# Formats the hand-written Dart code (120 columns, see analysis_options.yaml).
# Generated files (*.g.dart, *.freezed.dart, lib/l10n/app_localizations*.dart) are left alone:
# build_runner always writes them at 80 columns, and CI checks them by regenerating instead.
#
#   tool/format.sh          format in place
#   tool/format.sh --check  only report (exit 1 if something would change) - used by CI
set -euo pipefail
cd "$(dirname "$0")/.."
files=$(find lib test integration_test -name '*.dart' \
  ! -name '*.g.dart' ! -name '*.freezed.dart' ! -path 'lib/l10n/app_localizations*')
if [[ "${1:-}" == "--check" ]]; then
  # shellcheck disable=SC2086
  dart format --output=none --set-exit-if-changed $files
else
  # shellcheck disable=SC2086
  dart format $files
fi
