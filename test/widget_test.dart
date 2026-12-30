
import 'package:flutter_test/flutter_test.dart';
import 'package:tubes/main.dart';

void main() {
  testWidgets('TUNTASIN app berhasil dijalankan',
      (WidgetTester tester) async {
    await tester.pumpWidget(const TuntasinApp());

    expect(find.byType(TuntasinApp), findsOneWidget);
  });
}
