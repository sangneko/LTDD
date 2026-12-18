import 'package:do_an/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Expression game smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Thử Thách Biểu Cảm AR'), findsOneWidget);
    expect(find.text('Điểm: 0'), findsOneWidget);
    expect(find.text('Bắt đầu chơi'), findsOneWidget);
  });
}
