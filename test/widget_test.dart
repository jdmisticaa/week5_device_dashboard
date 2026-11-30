
import 'package:flutter_test/flutter_test.dart';
import 'package:week5_device_dashboard/main.dart';

void main() {
  testWidgets('Smart Device App loads successfully',
      (WidgetTester tester) async {
    await tester.pumpWidget(const SmartDeviceApp());

    expect(
      find.text('Smart Device Dashboard'),
      findsOneWidget,
    );
  });
}
