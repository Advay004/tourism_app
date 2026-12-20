import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Language code supplied by `main()` after reading the saved preference.
/// Tests and previews get English by default.
final initialLanguageCodeProvider = Provider<String>((ref) => 'en');

final localeProvider = StateProvider<Locale>((ref) {
  final code = ref.watch(initialLanguageCodeProvider);

  return Locale(code == 'ml' ? 'ml' : 'en');
});
