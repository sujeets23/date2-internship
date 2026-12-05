import 'package:flutter_test/flutter_test.dart';
import 'package:date2_app/main.dart';

void main() {
  testWidgets('Date2App renders without crashing', (WidgetTester tester) async {
    await tester.pumpWidget(const Date2App());
    expect(find.byType(Date2App), findsOneWidget);
  });
}
