import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/providers/locale_provider.dart';
import 'core/services/storage_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final languageCode = await StorageService.getLanguage();

  runApp(
    ProviderScope(
      overrides: [
        initialLanguageCodeProvider.overrideWithValue(languageCode),
      ],
      child: const CheraiTourismApp(),
    ),
  );
}
