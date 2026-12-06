import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kulak/data/api/api_exception.dart';
import 'package:kulak/data/api/auth_api.dart';

import 'support/fakes.dart';

AuthApi apiFor(Harness h) =>
    AuthApi(client: h.client, storage: h.storage, useMock: false);

void main() {
  group('AuthApi.login', () {
    test('sukses: mengembalikan user + token dan menyimpan token di secure storage',
        () async {
      Map<String, dynamic>? sentBody;
      final h = Harness((o) {
        sentBody = o.data as Map<String, dynamic>;
        return jsonResponse(200, tokenBody('jwt.aaa.bbb', email: 'a@kulak.test'));
      });

      final res = await apiFor(h).login('a@kulak.test', 'Password123');

      expect(sentBody, {'email': 'a@kulak.test', 'password': 'Password123'});
      expect(h.server.requests.single.path, '/auth/login');
      expect(h.server.requests.single.method, 'POST');
      expect(res.token, 'jwt.aaa.bbb');
      expect(res.user.email, 'a@kulak.test');
      expect(h.secure.data[tokenKey], 'jwt.aaa.bbb');
    });

    test('password salah (401): ApiException berisi pesan server, token tidak tersimpan',
        () async {
      final h = Harness(
        (o) => jsonResponse(401, {'message': 'Email atau kata sandi salah'}),
      );

      await expectLater(
        apiFor(h).login('a@kulak.test', 'salah'),
        throwsA(isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 401)
            .having((e) => e.message, 'message', 'Email atau kata sandi salah')),
      );

      expect(h.secure.data, isEmpty);
      expect(h.server.requests.length, 1); // tidak ada percobaan refresh
    });

    test('jaringan putus: pesan ramah, bukan error mentah', () async {
      final h = Harness((o) {
        throw DioException(
          requestOptions: o,
          type: DioExceptionType.connectionError,
        );
      });

      await expectLater(
        apiFor(h).login('a@kulak.test', 'Password123'),
        throwsA(isA<ApiException>()
            .having((e) => e.message, 'message', 'Tidak dapat terhubung ke server.')),
      );
    });
  });

  group('AuthApi.register', () {
    test('sukses (201): token tersimpan', () async {
      final h = Harness((o) => jsonResponse(201, tokenBody('reg.reg.reg')));

      final res = await apiFor(h).register(
        name: 'Penguji',
        email: 'uji@kulak.test',
        password: 'Password123',
        passwordConfirmation: 'Password123',
      );

      expect(res.token, 'reg.reg.reg');
      expect(h.secure.data[tokenKey], 'reg.reg.reg');
    });

    test('email sudah dipakai (422): fieldErrors terbaca, token tidak tersimpan', () async {
      final h = Harness((o) => jsonResponse(422, {
            'message': 'The given data was invalid.',
            'errors': {
              'email': ['The email has already been taken.'],
            },
          }));

      await expectLater(
        apiFor(h).register(
          name: 'Penguji',
          email: 'uji@kulak.test',
          password: 'Password123',
          passwordConfirmation: 'Password123',
        ),
        throwsA(isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 422)
            .having((e) => e.fieldErrors['email']?.first, 'email error',
                'The email has already been taken.')),
      );

      expect(h.secure.data, isEmpty);
    });
  });

  group('AuthApi.logout', () {
    test('sukses: mengirim Bearer token dan menghapus token lokal', () async {
      final h = Harness(
        (o) => jsonResponse(200, {'message': 'Berhasil logout'}),
        token: 'jwt.aaa.bbb',
      );

      await apiFor(h).logout();

      expect(h.server.requests.single.path, '/auth/logout');
      expect(h.server.requests.single.authorization, 'Bearer jwt.aaa.bbb');
      expect(h.secure.data, isEmpty);
    });

    test('token sudah kedaluwarsa (401): token lokal tetap dihapus, tanpa refresh', () async {
      final h = Harness(
        (o) => jsonResponse(401, {'message': 'Unauthenticated.'}),
        token: 'jwt.aaa.bbb',
      );

      await apiFor(h).logout();

      expect(h.secure.data, isEmpty);
      expect(h.server.count('/auth/refresh'), 0);
    });

    test('server error (500): token lokal tetap dihapus', () async {
      final h = Harness(
        (o) => jsonResponse(500, {'message': 'Server Error'}),
        token: 'jwt.aaa.bbb',
      );

      await apiFor(h).logout();

      expect(h.secure.data, isEmpty);
    });
  });

  group('AuthApi.getMe', () {
    test('sukses: membaca profil dari response /me dan memakai Bearer token', () async {
      final h = Harness((o) => jsonResponse(200, {
            'id': 3,
            'name': 'Penguji',
            'email': 'uji@kulak.test',
            'phone': '0812',
            'avatar_url': null,
          }), token: 'jwt.aaa.bbb');

      final user = await apiFor(h).getMe();

      expect(h.server.requests.single.authorization, 'Bearer jwt.aaa.bbb');
      expect(user.id, 3);
      expect(user.phone, '0812');
      expect(user.avatarUrl, isNull);
    });

    test('tanpa token: ditolak server (401), pengguna diarahkan ke login', () async {
      final h = Harness(
        (o) => jsonResponse(401, {'message': 'Unauthenticated.'}),
      );

      await expectLater(
        apiFor(h).getMe(),
        throwsA(isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 401)),
      );

      expect(h.server.requests.single.authorization, isNull);
      expect(h.unauthorizedCount, 1);
    });

    test('token kedaluwarsa: diperbarui otomatis lalu profil tetap terbaca', () async {
      final h = Harness((o) {
        if (o.path == '/auth/refresh') {
          return jsonResponse(200, tokenBody('new.new.new'));
        }
        if (o.headers['Authorization'] == 'Bearer old.old.old') {
          return jsonResponse(401, {'message': 'Unauthenticated.'});
        }
        return jsonResponse(200, {
          'id': 3,
          'name': 'Penguji',
          'email': 'uji@kulak.test',
          'phone': null,
          'avatar_url': null,
        });
      }, token: 'old.old.old');

      final user = await apiFor(h).getMe();

      expect(user.email, 'uji@kulak.test');
      expect(h.secure.data[tokenKey], 'new.new.new');
    });
  });
}