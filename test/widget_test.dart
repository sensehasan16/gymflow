import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gymflow/app.dart';

void main() {
  testWidgets('GymFlowApp renders without crashing', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: GymFlowApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Halo, Admin'), findsOneWidget);
  });
}
