import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_harness.dart';

Future<void> openRegister(WidgetTester tester) async {
  await pumpAuthApp(tester);
  await tester.tap(find.widgetWithText(OutlinedButton, 'Daftar sekarang'));
  await tester.pumpAndSettle();
}

Future<void> fill(
  WidgetTester tester, {
  String name = 'Budi',
  String email = 'budi@kulak.test',
  String pass = 'rahasia123',
  String confirm = 'rahasia123',
}) async {
  await tester.enterText(field('Nama lengkap'), name);
  await tester.enterText(field('Email'), email);
  await tester.enterText(field('Password'), pass);
  await tester.enterText(field('Konfirmasi password'), confirm);
}

Future<void> submit(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(FilledButton, 'Daftar'));
  await tester.pump();
}

void main() {
  group('UI Registrasi: validasi form (tanpa memanggil server)', () {
    testWidgets('form kosong menampilkan pesan wajib diisi', (tester) async {
      await openRegister(tester);

      await submit(tester);

      expect(find.text('Nama wajib diisi'), findsOneWidget);
      expect(find.text('Email wajib diisi'), findsOneWidget);
      expect(find.text('Password wajib diisi'), findsOneWidget);
    });

    testWidgets('password 7 karakter ditolak (minimal 8, sama dengan backend)',
        (tester) async {
      await openRegister(tester);

      await fill(tester, pass: '1234567', confirm: '1234567');
      await submit(tester);

      expect(find.text('Minimal 8 karakter'), findsOneWidget);
    });

    testWidgets('konfirmasi password yang beda ditolak', (tester) async {
      await openRegister(tester);

      await fill(tester, confirm: 'beda-sekali');
      await submit(tester);

      expect(find.text('Konfirmasi tidak sama'), findsOneWidget);
    });

    testWidgets('email tanpa @ ditolak', (tester) async {
      await openRegister(tester);

      await fill(tester, email: 'bukan-email');
      await submit(tester);

      expect(find.text('Format email tidak valid'), findsOneWidget);
    });
  });

  group('UI Registrasi: tampilan', () {
    testWidgets('password dan konfirmasi sama-sama tersembunyi', (tester) async {
      await openRegister(tester);

      expect(isObscured(tester, 'Password'), isTrue);
      expect(isObscured(tester, 'Konfirmasi password'), isTrue);

      await tester.tap(find.byIcon(Icons.visibility));
      await tester.pump();

      expect(isObscured(tester, 'Password'), isFalse);
      expect(isObscured(tester, 'Konfirmasi password'), isFalse);
    });
  });
}