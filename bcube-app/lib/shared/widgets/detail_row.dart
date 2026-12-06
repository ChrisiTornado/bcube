import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// Label on the left, value on the right: summaries (checkout, booking details).
class DetailRow extends StatelessWidget {
  const DetailRow({super.key, required this.label, required this.value, this.emphasized = false});

  final String label;
  final String value;

  /// The total: large and in the accent colour.
  final bool emphasized;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 110, child: Text(label, style: BcubeTextStyles.caption)),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: emphasized ? BcubeTextStyles.headline.copyWith(color: BcubeColors.accent) : BcubeTextStyles.body,
          ),
        ),
      ],
    ),
  );
}
