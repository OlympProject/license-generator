import 'package:flutter_test/flutter_test.dart';

import 'package:license_admin/app.dart';

void main() {
  testWidgets('app renders shell', (WidgetTester tester) async {
    await tester.pumpWidget(const LicenseAdminApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Olymp License Generator'), findsOneWidget);
    expect(find.text('Keys'), findsOneWidget);
    expect(find.text('Create'), findsOneWidget);
    expect(find.text('Verify'), findsOneWidget);
  });
}
