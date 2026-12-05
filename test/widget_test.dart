import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kami_kerjain/utils/helpers.dart';
import 'package:kami_kerjain/widgets/auth_footer.dart';
import 'package:kami_kerjain/widgets/custom_textfield.dart';

void main() {
  group('Helpers unit tests', () {
    test('formatRupiah formats numbers with thousand separators', () {
      expect(formatRupiah(0), 'Rp 0');
      expect(formatRupiah(50000), 'Rp 50.000');
      expect(formatRupiah(1250000), 'Rp 1.250.000');
    });

    test('getStatusLabel maps known booking statuses to Indonesian', () {
      expect(getStatusLabel('pending'), 'Menunggu');
      expect(getStatusLabel('accepted'), 'Diterima');
      expect(getStatusLabel('in_progress'), 'Berlangsung');
      expect(getStatusLabel('completed'), 'Selesai');
      expect(getStatusLabel('rejected'), 'Ditolak');
      expect(getStatusLabel('cancelled'), 'Dibatalkan');
      expect(getStatusLabel('unknown'), 'Tidak Diketahui');
    });

    test('formatTanggal formats Indonesian date', () {
      expect(formatTanggal(DateTime(2026, 12, 5)), '5 Desember 2026');
    });

    test('formatWaktuChat handles today, yesterday, and older dates', () {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day, 9, 5);
      final yesterday = DateTime(now.year, now.month, now.day)
          .subtract(const Duration(days: 1));
      final older = DateTime(2025, 1, 7);

      expect(formatWaktuChat(today), '09:05');
      expect(formatWaktuChat(yesterday), 'Kemarin');
      expect(formatWaktuChat(older), '07/01/2025');
    });

    test('formatWaktuRelatif formats recent timestamps', () {
      final now = DateTime.now();
      expect(formatWaktuRelatif(now), 'Baru saja');
      expect(
        formatWaktuRelatif(now.subtract(const Duration(minutes: 5))),
        '5 menit yang lalu',
      );
    });
  });

  group('Core widget tests', () {
    testWidgets('CustomTextField displays hint and triggers validator',
        (WidgetTester tester) async {
      final formKey = GlobalKey<FormState>();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Form(
              key: formKey,
              child: CustomTextField(
                hintText: 'Email',
                validator: (v) =>
                    (v == null || v.isEmpty) ? 'Email wajib diisi' : null,
              ),
            ),
          ),
        ),
      );

      expect(find.text('Email'), findsOneWidget);
      expect(formKey.currentState!.validate(), isFalse);
      await tester.pump();
      expect(find.text('Email wajib diisi'), findsOneWidget);
    });

    testWidgets('AuthFooter renders label and handles button tap',
        (WidgetTester tester) async {
      var tapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AuthFooter(
              text: 'Belum punya akun?',
              buttonText: 'Buat Akun',
              onPressed: () => tapped = true,
            ),
          ),
        ),
      );

      expect(find.text('Belum punya akun?'), findsOneWidget);
      expect(find.text('Buat Akun'), findsOneWidget);

      await tester.tap(find.text('Buat Akun'));
      await tester.pump();
      expect(tapped, isTrue);
    });
  });
}
