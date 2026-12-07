import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../core/models/incident.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/headers.dart';

extension IncidentStatusText on IncidentStatus {
  String label(AppLocalizations l10n) => switch (this) {
    IncidentStatus.open => l10n.incidentStatusOpen,
    IncidentStatus.inProgress => l10n.incidentStatusInProgress,
    IncidentStatus.resolved => l10n.incidentStatusResolved,
  };
}

class IncidentStatusTag extends StatelessWidget {
  const IncidentStatusTag({super.key, required this.status});

  final IncidentStatus status;

  @override
  Widget build(BuildContext context) {
    final (color, icon) = switch (status) {
      IncidentStatus.open => (BcubeColors.danger, Icons.report_rounded),
      IncidentStatus.inProgress => (BcubeColors.accent, Icons.build_rounded),
      IncidentStatus.resolved => (BcubeColors.success, Icons.check_circle_rounded),
    };
    return BcubeTag(label: status.label(AppLocalizations.of(context)), icon: icon, color: color);
  }
}
