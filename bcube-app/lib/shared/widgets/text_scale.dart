import 'package:material_ui/material_ui.dart';

/// Whether the user picked a large system text size (about 130 % and up): rows that put text
/// next to text should stack instead.
bool usesLargeText(BuildContext context) => MediaQuery.textScalerOf(context).scale(10) >= 13;
