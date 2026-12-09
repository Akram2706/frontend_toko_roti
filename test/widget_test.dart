import 'package:flutter_test/flutter_test.dart';

import 'package:jeje/main.dart';

void main() {
  testWidgets('Login screen tampil saat aplikasi dibuka', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('JEJE BAKERY'), findsOneWidget);
    expect(find.text('LOGIN'), findsOneWidget);
  });
}
