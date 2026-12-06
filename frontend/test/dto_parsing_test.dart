import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kulak/data/api/api_exception.dart';
import 'package:kulak/data/models/auth_response.dart';
import 'package:kulak/data/models/user.dart';
import 'package:kulak/features/home/data/product.dart';

void main() {
  group('Product.fromJson (response /items backend)', () {
    final item = {
      'id': 1,
      'name': 'Sepeda Gunung',
      'description': 'Bekas, mulus',
      'price': 1500000,
      'seller_name': 'Pandi',
      'seller_phone': '0812',
      'location': 'Malang',
      'image_url': null,
      'latitude': '-7.9',
      'longitude': '112.6',
      'status': 'active',
    };

    test('membaca semua field dari bentuk backend', () {
      final p = Product.fromJson(item);

      expect(p.id, 1);
      expect(p.name, 'Sepeda Gunung');
      expect(p.price, 1500000);
      expect(p.sellerName, 'Pandi');
      expect(p.sellerPhone, '0812');
      expect(p.location, 'Malang');
      expect(p.imageUrl, isNull);
    });

    test('harga berbentuk string tetap terbaca sebagai angka', () {
      final p = Product.fromJson({...item, 'price': '150000'});

      expect(p.price, 150000);
    });

    test('field yang hilang memakai nilai bawaan, tidak melempar error', () {
      final p = Product.fromJson({'id': 5});

      expect(p.id, 5);
      expect(p.name, 'Barang');
      expect(p.description, '');
      expect(p.price, 0);
      expect(p.sellerName, 'Penjual');
      expect(p.location, 'Lokasi tidak tersedia');
      expect(p.imageUrl, isNull);
      expect(p.sellerPhone, isNull);
    });

    test('bentuk penjual bersarang (seller: {name, phone}) juga terbaca', () {
      final p = Product.fromJson({
        'id': 2,
        'name': 'Laptop',
        'seller': {'name': 'Farel', 'phone': '0811'},
      });

      expect(p.sellerName, 'Farel');
      expect(p.sellerPhone, '0811');
    });

    test('toJson lalu fromJson menghasilkan data yang sama', () {
      final p = Product.fromJson(item);
      final again = Product.fromJson(p.toJson());

      expect(again.id, p.id);
      expect(again.name, p.name);
      expect(again.price, p.price);
      expect(again.sellerPhone, p.sellerPhone);
    });

    test('daftar dari {"data": [...]} diubah menjadi list Product', () {
      final body = {
        'data': [item, {...item, 'id': 2, 'name': 'Laptop Lama'}],
      };

      final products = (body['data'] as List)
          .map((e) => Product.fromJson(e as Map<String, dynamic>))
          .toList();

      expect(products.length, 2);
      expect(products.last.name, 'Laptop Lama');
    });
  });

  group('AuthResponse.fromJson (login, register, refresh)', () {
    test('bentuk backend: access_token + user, tanpa pembungkus data', () {
      final res = AuthResponse.fromJson({
        'access_token': 'aaa.bbb.ccc',
        'token_type': 'bearer',
        'expires_in': 3600,
        'user': {'id': 1, 'name': 'Pandi', 'email': 'pandi@example.com'},
      });

      expect(res.token, 'aaa.bbb.ccc');
      expect(res.user.id, 1);
      expect(res.user.email, 'pandi@example.com');
    });

    test('field tambahan dari server diabaikan', () {
      final res = AuthResponse.fromJson({
        'access_token': 'aaa.bbb.ccc',
        'extra_field': 'abaikan',
        'user': {'id': 1, 'name': 'A', 'email': 'a@b.c', 'role': 'admin'},
      });

      expect(res.user.name, 'A');
    });

    test('access_token diutamakan dibanding token', () {
      final res = AuthResponse.fromJson({
        'access_token': 'dari-access',
        'token': 'dari-token',
        'user': {'id': 1, 'name': 'A', 'email': 'a@b.c'},
      });

      expect(res.token, 'dari-access');
    });

    test('tanpa token: gagal jelas (tidak diam-diam menghasilkan token kosong)', () {
      expect(
        () => AuthResponse.fromJson({
          'user': {'id': 1, 'name': 'A', 'email': 'a@b.c'},
        }),
        throwsA(isA<Error>()),
      );
    });
  });

  group('User', () {
    test('toJson tidak membawa password', () {
      const user = User(id: 1, name: 'A', email: 'a@b.c');

      expect(user.toJson().containsKey('password'), isFalse);
    });

    test('phone dan avatar_url boleh null', () {
      final user = User.fromJson({'id': 1, 'name': 'A', 'email': 'a@b.c'});

      expect(user.phone, isNull);
      expect(user.avatarUrl, isNull);
    });
  });

  group('ApiException.fromDio', () {
    DioException error({int? status, dynamic body, DioExceptionType? type}) {
      final req = RequestOptions(path: '/x');
      return DioException(
        requestOptions: req,
        type: type ?? DioExceptionType.badResponse,
        response: status == null
            ? null
            : Response(requestOptions: req, statusCode: status, data: body),
      );
    }

    test('401: membaca message, tanpa fieldErrors', () {
      final ex = ApiException.fromDio(
        error(status: 401, body: {'message': 'Email atau kata sandi salah'}),
      );

      expect(ex.statusCode, 401);
      expect(ex.message, 'Email atau kata sandi salah');
      expect(ex.fieldErrors, isEmpty);
    });

    test('422: beberapa kolom sekaligus', () {
      final ex = ApiException.fromDio(error(status: 422, body: {
        'message': 'The given data was invalid.',
        'errors': {
          'email': ['Email sudah dipakai'],
          'password': ['Minimal 8 karakter', 'Konfirmasi tidak sama'],
        },
      }));

      expect(ex.fieldErrors['email'], ['Email sudah dipakai']);
      expect(ex.fieldErrors['password']?.length, 2);
    });

    test('tidak ada koneksi: pesan ramah', () {
      final ex = ApiException.fromDio(
        error(type: DioExceptionType.connectionError),
      );

      expect(ex.message, 'Tidak dapat terhubung ke server.');
      expect(ex.statusCode, isNull);
    });

    test('timeout koneksi: pesan ramah', () {
      final ex = ApiException.fromDio(
        error(type: DioExceptionType.connectionTimeout),
      );

      expect(ex.message, 'Tidak dapat terhubung ke server.');
    });

    test('body bukan JSON (mis. halaman HTML 500): pesan bawaan', () {
      final ex = ApiException.fromDio(
        error(status: 500, body: '<html>Server Error</html>'),
      );

      expect(ex.statusCode, 500);
      expect(ex.message, 'Terjadi kesalahan. Coba lagi.');
    });
  });
}