// Pemeriksaan keamanan token secara statis: memindai kode di lib/.
// `flutter test` dijalankan dari folder frontend, jadi path 'lib' relatif ke sana.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

List<File> dartFiles() => Directory('lib')
    .listSync(recursive: true)
    .whereType<File>()
    .where((f) => f.path.endsWith('.dart'))
    .toList();

String rel(File f) => f.path;

/// Baris yang memanggil fungsi pencetak log.
final _logCall = RegExp(r'\b(print|debugPrint|log|developer\.log)\s*\(');

void main() {
  test('tes dijalankan dari folder frontend (lib/ ditemukan)', () {
    expect(Directory('lib').existsSync(), isTrue);
    expect(dartFiles(), isNotEmpty);
  });

  group('Token tidak tampil di log', () {
    test('Dio tidak memakai LogInterceptor (yang mencetak header Authorization)', () {
      final offenders = [
        for (final f in dartFiles())
          if (f.readAsStringSync().contains('LogInterceptor')) rel(f),
      ];

      expect(offenders, isEmpty, reason: 'LogInterceptor ditemukan di: $offenders');
    });

    test('tidak ada print/debugPrint/log yang memuat kredensial (JWT, header, password)', () {
      final secret = RegExp(
        r'access_token|authorization|bearer|tokenStorage|auth_token|password',
        caseSensitive: false,
      );
      final offenders = <String>[];
      for (final f in dartFiles()) {
        final lines = f.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          if (_logCall.hasMatch(lines[i]) && secret.hasMatch(lines[i])) {
            offenders.add('${rel(f)}:${i + 1}');
          }
        }
      }

      expect(offenders, isEmpty, reason: 'Log memuat kredensial di: $offenders');
    });

    test('token FCM (perangkat) juga tidak dicetak ke log', () {
      final offenders = <String>[];
      for (final f in dartFiles()) {
        final lines = f.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          final line = lines[i];
          if (_logCall.hasMatch(line) &&
              (line.contains('getToken') || line.toUpperCase().contains('FCM TOKEN'))) {
            offenders.add('${rel(f)}:${i + 1}');
          }
        }
      }

      expect(offenders, isEmpty, reason: 'Token FCM dicetak di: $offenders');
    });
  });

  group('JWT hanya disimpan di secure storage', () {
    test('kunci penyimpanan token hanya dipakai di token_storage.dart', () {
      final offenders = [
        for (final f in dartFiles())
          if (!f.path.endsWith('token_storage.dart') &&
              f.readAsStringSync().contains("'auth_token'"))
            rel(f),
      ];

      expect(offenders, isEmpty, reason: 'Kunci token dipakai di luar TokenStorage: $offenders');
    });

    test('TokenStorage memakai FlutterSecureStorage', () {
      final file = dartFiles().firstWhere((f) => f.path.endsWith('token_storage.dart'));

      expect(file.readAsStringSync(), contains('FlutterSecureStorage'));
    });

    test('SharedPreferences dan Hive tidak dipakai untuk token', () {
      final plain = RegExp(r'SharedPreferences|Hive\.|openBox');
      final tokenWords = RegExp(r'access_token|auth_token|tokenStorage|jwt', caseSensitive: false);
      final offenders = [
        for (final f in dartFiles())
          if (plain.hasMatch(f.readAsStringSync()) && tokenWords.hasMatch(f.readAsStringSync()))
            rel(f),
      ];

      expect(offenders, isEmpty,
          reason: 'File penyimpanan biasa menyebut token: $offenders');
    });

    test('token tidak diselipkan di URL (query string)', () {
      final inUrl = RegExp(r'''[?&]token=|queryParameters:\s*\{[^}]*token''', caseSensitive: false);
      final offenders = [
        for (final f in dartFiles())
          if (inUrl.hasMatch(f.readAsStringSync())) rel(f),
      ];

      expect(offenders, isEmpty, reason: 'Token terlihat di URL pada: $offenders');
    });
  });
}