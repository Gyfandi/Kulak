import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

void main() {
  group('ApiClient: header Authorization', () {
    test('menempelkan Bearer token dari secure storage', () async {
      final h = Harness(
        (o) => jsonResponse(200, {'ok': true}),
        token: 'abc.def.ghi',
      );

      await h.client.dio.get('/me');

      expect(h.server.requests.single.authorization, 'Bearer abc.def.ghi');
    });

    test('tanpa token tersimpan: tidak ada header Authorization', () async {
      final h = Harness((o) => jsonResponse(200, {'data': []}));

      await h.client.dio.get('/items');

      expect(h.server.requests.single.authorization, isNull);
    });
  });

  group('ApiClient: 401 dan refresh token', () {
    test('401 -> refresh sekali -> request diulang dengan token baru', () async {
      final h = Harness((o) {
        if (o.path == '/auth/refresh') {
          return jsonResponse(200, tokenBody('new.new.new'));
        }
        if (o.headers['Authorization'] == 'Bearer old.old.old') {
          return jsonResponse(401, {'message': 'Unauthenticated.'});
        }
        return jsonResponse(200, {'id': 1});
      }, token: 'old.old.old');

      final res = await h.client.dio.get('/me');

      expect(res.statusCode, 200);
      expect(await h.storage.read(), 'new.new.new');
      expect(
        h.server.requests.map((r) => '${r.path} ${r.authorization}').toList(),
        [
          '/me Bearer old.old.old',
          '/auth/refresh Bearer old.old.old', // refresh memakai token lama
          '/me Bearer new.new.new', // request diulang dengan token baru
        ],
      );
      expect(h.unauthorizedCount, 0);
    });

    test('refresh gagal: token dihapus, pengguna diarahkan ke login, error 401 diteruskan',
        () async {
      final h = Harness(
        (o) => jsonResponse(401, {'message': 'Token tidak valid'}),
        token: 'old.old.old',
      );

      await expectLater(
        h.client.dio.get('/me'),
        throwsA(isA<DioException>()
            .having((e) => e.response?.statusCode, 'statusCode', 401)),
      );

      expect(await h.storage.read(), isNull);
      expect(h.unauthorizedCount, 1);
    });

    test('tanpa token sama sekali: tidak memanggil refresh, langsung ke login', () async {
      final h = Harness((o) => jsonResponse(401, {'message': 'Unauthenticated.'}));

      await expectLater(
        h.client.dio.get('/me'),
        throwsA(isA<DioException>()
            .having((e) => e.response?.statusCode, 'statusCode', 401)),
      );

      expect(h.server.count('/auth/refresh'), 0);
      expect(h.unauthorizedCount, 1);
    });

    test('login salah (401): tidak memicu refresh dan token lama tidak dihapus', () async {
      final h = Harness(
        (o) => jsonResponse(401, {'message': 'Email atau kata sandi salah'}),
        token: 'keep.keep.keep',
      );

      await expectLater(
        h.client.dio.post('/auth/login', data: {'email': 'a@b.c', 'password': 'x'}),
        throwsA(isA<DioException>()),
      );

      expect(h.server.count('/auth/refresh'), 0);
      expect(h.unauthorizedCount, 0);
      expect(await h.storage.read(), 'keep.keep.keep');
    });

    test('hanya mengulang satu kali, tidak berulang tanpa batas', () async {
      final h = Harness((o) {
        if (o.path == '/auth/refresh') {
          return jsonResponse(200, tokenBody('new.new.new'));
        }
        return jsonResponse(401, {'message': 'Unauthenticated.'}); // selalu 401
      }, token: 'old.old.old');

      await expectLater(h.client.dio.get('/me'), throwsA(isA<DioException>()));

      expect(h.server.count('/me'), 2); // awal + satu kali ulang
      expect(h.server.count('/auth/refresh'), 1);
      expect(await h.storage.read(), isNull);
      expect(h.unauthorizedCount, 1);
    });

    test('beberapa request 401 bersamaan memakai satu proses refresh', () async {
      final h = Harness((o) async {
        if (o.path == '/auth/refresh') {
          await Future<void>.delayed(const Duration(milliseconds: 50));
          return jsonResponse(200, tokenBody('new.new.new'));
        }
        if (o.headers['Authorization'] == 'Bearer old.old.old') {
          return jsonResponse(401, {'message': 'Unauthenticated.'});
        }
        return jsonResponse(200, {'ok': true});
      }, token: 'old.old.old');

      final results = await Future.wait([
        h.client.dio.get('/me'),
        h.client.dio.get('/favorites'),
      ]);

      expect(results.map((r) => r.statusCode), [200, 200]);
      expect(h.server.count('/auth/refresh'), 1);
      expect(await h.storage.read(), 'new.new.new');
    });

    test('refresh dikirim sebagai POST ke /auth/refresh', () async {
      final h = Harness((o) {
        if (o.path == '/auth/refresh') {
          return jsonResponse(200, tokenBody('new.new.new'));
        }
        if (o.headers['Authorization'] == 'Bearer old.old.old') {
          return jsonResponse(401, {'message': 'Unauthenticated.'});
        }
        return jsonResponse(200, {'ok': true});
      }, token: 'old.old.old');

      await h.client.dio.get('/me');

      final refreshCalls =
          h.server.requests.where((r) => r.path == '/auth/refresh').toList();
      expect(refreshCalls.single.method, 'POST');
    });
  });
}