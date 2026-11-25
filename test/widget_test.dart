import 'package:flutter_test/flutter_test.dart';
import 'package:myportofolio_mobile/main.dart';

void main() {
  testWidgets('MyPortfolio home page displays correctly', (
    WidgetTester tester,
  ) async {
    // Menjalankan aplikasi.
    await tester.pumpWidget(const MyApp());

    // Menunggu seluruh proses rendering selesai.
    await tester.pumpAndSettle();

    // Memastikan halaman utama berhasil ditampilkan.
    expect(find.text('Selamat datang di MyPortfolio Mobile!'), findsOneWidget);

    // Memastikan informasi pengguna ditampilkan.
    expect(find.text('2506537606'), findsOneWidget);
    expect(find.text('Marsya Rizka Aulia'), findsOneWidget);

    // Memastikan menu utama tersedia.
    expect(find.text('Lihat Proyek'), findsOneWidget);
    expect(find.text('Tambah Proyek'), findsOneWidget);
  });
}
