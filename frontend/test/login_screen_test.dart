import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_harness.dart';

void main() {
  group('UI Login: tampilan', () {
    testWidgets('menampilkan judul, kolom email, password, dan tombol', (tester) async {
      await pumpAuthApp(tester);

      expect(find.text('Masuk ke Kulak'), findsOneWidget);
      expect(field('Email'), findsOneWidget);
      expect(field('Password'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Masuk'), findsOneWidget);
      expect(find.widgetWithText(OutlinedButton, 'Daftar sekarang'), findsOneWidget);
    });

    testWidgets('password tersembunyi, tombol mata menampilkannya', (tester) async {
      await pumpAuthApp(tester);
      expect(isObscured(tester, 'Password'), isTrue);

      await tester.tap(find.byIcon(Icons.visibility));
      await tester.pump();

      expect(isObscured(tester, 'Password'), isFalse);
      expect(find.byIcon(Icons.visibility_off), findsOneWidget);
    });
  });

  group('UI Login: validasi form (tanpa memanggil server)', () {
    testWidgets('form kosong menampilkan pesan wajib diisi', (tester) async {
      await pumpAuthApp(tester);

      await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
      await tester.pump();

      expect(find.text('Email wajib diisi'), findsOneWidget);
      expect(find.text('Password wajib diisi'), findsOneWidget);
    });

    testWidgets('email tanpa @ ditolak', (tester) async {
      await pumpAuthApp(tester);

      await tester.enterText(field('Email'), 'bukan-email');
      await tester.enterText(field('Password'), 'rahasia123');
      await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
      await tester.pump();

      expect(find.text('Format email tidak valid'), findsOneWidget);
      expect(find.text('Password wajib diisi'), findsNothing);
    });
  });

  group('UI Login: navigasi', () {
    testWidgets('"Daftar sekarang" membuka layar registrasi', (tester) async {
      await pumpAuthApp(tester);

      await tester.tap(find.widgetWithText(OutlinedButton, 'Daftar sekarang'));
      await tester.pumpAndSettle();

      expect(find.text('Registrasi'), findsOneWidget);
      expect(find.text('Masuk ke Kulak'), findsNothing);
    });
  });
}