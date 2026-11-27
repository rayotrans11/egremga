import 'package:flutter_test/flutter_test.dart';
import 'package:air_merge/main.dart';

void main() {
  testWidgets('AirMerge app launches smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const AirMergeApp());
    expect(find.byType(AirMergeApp), findsOneWidget);
  });
}
