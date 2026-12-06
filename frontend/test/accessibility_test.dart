import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_harness.dart';

void main() {
  final guidelines = <String, AccessibilityGuideline>{
    'area sentuh Android (min 48x48)': androidTapTargetGuideline,
    'area sentuh iOS (min 44x44)': iOSTapTargetGuideline,
    'tombol punya label untuk pembaca layar': labeledTapTargetGuideline,
    'kontras teks cukup': textContrastGuideline,
  };

  group('Accessibility: layar login', () {
    for (final g in guidelines.entries) {
      testWidgets(g.key, (tester) async {
        final handle = tester.ensureSemantics();
        await pumpAuthApp(tester);

        await expectLater(tester, meetsGuideline(g.value));
        handle.dispose();
      });
    }

    testWidgets('kolom input punya label semantik', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpAuthApp(tester);

      expect(find.bySemanticsLabel(RegExp('Email')), findsWidgets);
      expect(find.bySemanticsLabel(RegExp('Password')), findsWidgets);
      handle.dispose();
    });
  });

  group('Accessibility: layar registrasi', () {
    for (final g in guidelines.entries) {
      testWidgets(g.key, (tester) async {
        final handle = tester.ensureSemantics();
        await pumpAuthApp(tester);
        await tester.tap(find.widgetWithText(OutlinedButton, 'Daftar sekarang'));
        await tester.pumpAndSettle();

        await expectLater(tester, meetsGuideline(g.value));
        handle.dispose();
      });
    }

    testWidgets('semua kolom input punya label semantik', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpAuthApp(tester);
      await tester.tap(find.widgetWithText(OutlinedButton, 'Daftar sekarang'));
      await tester.pumpAndSettle();

      for (final label in ['Nama lengkap', 'Email', 'Password', 'Konfirmasi password']) {
        expect(find.bySemanticsLabel(RegExp(label)), findsWidgets, reason: label);
      }
      handle.dispose();
    });
  });
}