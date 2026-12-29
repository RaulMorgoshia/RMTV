import 'package:flutter_test/flutter_test.dart';

import 'package:rmtv/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const MyTvApp());
    expect(find.byType(MyTvApp), findsOneWidget);
  });
}
