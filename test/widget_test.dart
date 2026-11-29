
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/main.dart';

void main() {
  testWidgets('KosFinder menampilkan halaman konfigurasi',
      (WidgetTester tester) async {
    await tester.pumpWidget(const KosFinderApp());

    expect(find.text('KosFinder'), findsOneWidget);
    expect(find.text('Selamat Datang di KosFinder'), findsOneWidget);
  });
}
