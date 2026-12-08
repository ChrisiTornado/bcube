import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'core/config/api_base_url.dart';
import 'core/time/vienna_time.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  ViennaTime.init();
  await initializeDateFormatting('de_AT');
  await initializeDateFormatting('en_GB');
  final prefs = await SharedPreferences.getInstance();

  runApp(ProviderScope(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)], child: const BcubeApp()));
}
