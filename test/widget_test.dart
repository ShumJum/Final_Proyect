import 'package:flutter_test/flutter_test.dart';
import 'package:final_proyect/main.dart' as app;

void main() {
  testWidgets('App starts without errors', (WidgetTester tester) async {
    app.main();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
