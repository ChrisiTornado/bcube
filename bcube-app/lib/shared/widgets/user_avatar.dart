import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/models/user.dart';

/// Initials in an accent circle. Used for the own account and in the admin user list.
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.user, this.radius = 28});

  final User user;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: CircleAvatar(
        radius: radius,
        backgroundColor: BcubeColors.accent.withValues(alpha: 0.18),
        child: Text(
          user.initials,
          style: TextStyle(color: BcubeColors.accent, fontWeight: FontWeight.w800, fontSize: radius * 0.64),
        ),
      ),
    );
  }
}
