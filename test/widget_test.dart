import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:cherai_tourism_connect/app/app.dart';

void main() {
  testWidgets('App renders and localizes its splash screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(child: CheraiTourismApp()),
    );
    await tester.pump();

    expect(find.byType(CheraiTourismApp), findsOneWidget);
    expect(find.text('Cherai Tourism Connect'), findsOneWidget);

    // Dispose the tree so the splash bootstrap timer is cancelled.
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
