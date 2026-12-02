import 'package:flutter_test/flutter_test.dart';
import 'package:habit_mobile/main.dart';

void main() {
  testWidgets('HabitApp renders splash branding', (WidgetTester tester) async {
    await tester.pumpWidget(const HabitApp());
    expect(find.text('SAHABAT SDAM'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
  });
}
