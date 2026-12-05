import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The current time. Overridden in tests so "today" and "in the past" are fixed.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
