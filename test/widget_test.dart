import 'package:flutter_test/flutter_test.dart';
import 'package:clear_video/main.dart';

void main() {
  testWidgets('App launches and shows title', (WidgetTester tester) async {
    await tester.pumpWidget(const ClearVideoApp());
    expect(find.text('清影'), findsOneWidget);
  });
}
