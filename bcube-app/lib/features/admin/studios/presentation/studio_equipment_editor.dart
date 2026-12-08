import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../l10n/app_localizations.dart';

/// One editable row: category key + name.
class EquipmentRow {
  EquipmentRow({required this.category, String name = ''}) : name = TextEditingController(text: name);

  String category;
  final TextEditingController name;
}

/// The cube's equipment list: category, name, move up, remove; categories and the limit come from
/// studio-service's rules.
class StudioEquipmentEditor extends StatelessWidget {
  const StudioEquipmentEditor({
    super.key,
    required this.rows,
    required this.categories,
    required this.maxItems,
    required this.onChanged,
  });

  final List<EquipmentRow> rows;
  final List<({String key, String label})> categories;
  final int maxItems;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.adminStudioEquipment, style: BcubeTextStyles.body),
        Text(l10n.adminStudioEquipmentHint(maxItems), style: BcubeTextStyles.caption),
        const SizedBox(height: BcubeSpacing.sm),
        for (final (index, row) in rows.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: BcubeSpacing.sm),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 140,
                  child: DropdownButtonFormField<String>(
                    initialValue: categories.any((option) => option.key == row.category) ? row.category : null,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: l10n.adminStudioEquipmentCategory),
                    items: [
                      for (final option in categories)
                        DropdownMenuItem(
                          value: option.key,
                          child: Text(option.label, overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    validator: (value) => value == null ? l10n.validationRequiredField : null,
                    onChanged: (value) {
                      if (value != null) row.category = value;
                    },
                  ),
                ),
                const SizedBox(width: BcubeSpacing.sm),
                Expanded(
                  child: TextFormField(
                    controller: row.name,
                    maxLength: 100,
                    decoration: InputDecoration(labelText: l10n.adminStudioEquipmentName, counterText: ''),
                    validator: (value) => (value ?? '').trim().isEmpty ? l10n.validationRequiredField : null,
                  ),
                ),
                IconButton(
                  tooltip: l10n.adminStudioEquipmentUp,
                  icon: const Icon(Icons.arrow_upward_rounded),
                  onPressed: index == 0
                      ? null
                      : () {
                          rows.insert(index - 1, rows.removeAt(index));
                          onChanged();
                        },
                ),
                IconButton(
                  tooltip: l10n.adminStudioEquipmentRemove,
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () {
                    rows.removeAt(index).name.dispose();
                    onChanged();
                  },
                ),
              ],
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            icon: const Icon(Icons.add_rounded),
            label: Text(l10n.adminStudioEquipmentAdd),
            onPressed: rows.length >= maxItems || categories.isEmpty
                ? null
                : () {
                    // The same category as the last row: equipment is usually entered by group.
                    rows.add(EquipmentRow(category: rows.isEmpty ? categories.first.key : rows.last.category));
                    onChanged();
                  },
          ),
        ),
      ],
    );
  }
}
