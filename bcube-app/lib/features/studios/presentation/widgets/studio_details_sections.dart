import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../core/models/studio.dart';
import '../../../../core/rules/rules.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/bcube_card.dart';

/// Room facts, equipment by category, house rules, and (admins only) how to get in. Each part
/// shows only when the cube has it.
class StudioDetailsSections extends ConsumerWidget {
  const StudioDetailsSections({super.key, required this.studio});

  final Studio studio;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final policy = ref.watch(studioPolicyProvider).value;
    final equipment = studio.equipment ?? const <EquipmentItem>[];
    final houseRules = studio.houseRules?.trim() ?? '';
    final access = studio.accessInstructions?.trim() ?? '';

    // Grouped in the rules' category order; unknown keys last.
    final groups = <String, List<String>>{};
    for (final option in policy?.equipmentCategories ?? const <({String key, String label})>[]) {
      final names = [
        for (final item in equipment)
          if (item.category == option.key) item.name,
      ];
      if (names.isNotEmpty) groups[option.label] = names;
    }
    for (final item in equipment) {
      final known = policy?.equipmentCategories.any((option) => option.key == item.category) ?? false;
      if (!known) groups.putIfAbsent(policy?.categoryLabel(item.category) ?? item.category, () => []).add(item.name);
    }

    final facts = [
      if (studio.capacity != null) (Icons.groups_outlined, l10n.studioCapacity(studio.capacity!)),
      if (studio.sizeSqm != null) (Icons.square_foot, l10n.studioSize(studio.sizeSqm!)),
      if (equipment.isNotEmpty) (Icons.mic_none_rounded, l10n.studioEquipmentCount(equipment.length)),
    ];

    Widget section(String title, Widget child) => Padding(
      padding: const EdgeInsets.only(top: BcubeSpacing.md),
      child: BcubeCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: BcubeTextStyles.headline),
            const SizedBox(height: BcubeSpacing.sm),
            child,
          ],
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (facts.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: BcubeSpacing.md),
            child: Wrap(
              spacing: BcubeSpacing.sm,
              runSpacing: BcubeSpacing.xs,
              children: [
                for (final (icon, label) in facts)
                  Chip(
                    avatar: Icon(icon, size: 18, color: BcubeColors.accent),
                    label: Text(label),
                  ),
              ],
            ),
          ),
        if (groups.isNotEmpty)
          section(
            l10n.studioEquipment,
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final entry in groups.entries) ...[
                  Text(entry.key, style: BcubeTextStyles.caption),
                  const SizedBox(height: 4),
                  for (final name in entry.value)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Text('• $name', style: BcubeTextStyles.bodySecondary),
                    ),
                  const SizedBox(height: BcubeSpacing.sm),
                ],
              ],
            ),
          ),
        if (houseRules.isNotEmpty)
          section(l10n.studioHouseRules, Text(houseRules, style: BcubeTextStyles.bodySecondary)),
        if (access.isNotEmpty)
          section(
            l10n.studioAccessAdmin,
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(access, style: BcubeTextStyles.bodySecondary),
                const SizedBox(height: BcubeSpacing.xs),
                Text(l10n.studioAccessAdminHint, style: BcubeTextStyles.caption),
              ],
            ),
          ),
      ],
    );
  }
}
