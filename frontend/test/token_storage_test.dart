import 'package:flutter_test/flutter_test.dart';
import 'package:kulak/data/storage/token_storage.dart';

import 'support/fakes.dart';

void main() {
  late FakeSecureStorage secure;
  late TokenStorage storage;

  setUp(() {
    secure = FakeSecureStorage();
    storage = TokenStorage(secure);
  });

  group('TokenStorage (secure storage)', () {
    test('read mengembalikan null kalau belum ada token', () async {
      expect(await storage.read(), isNull);
    });

    test('save menyimpan token di secure storage, hanya di satu kunci', () async {
      await storage.save('aaa.bbb.ccc');

      expect(secure.data, {tokenKey: 'aaa.bbb.ccc'});
    });

    test('read mengembalikan token yang disimpan persis sama', () async {
      const jwt =
          'eyJ0eXAiOiJKV1QiLCJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxIiwiaWF0IjoxNzAwMDAwMDAwfQ.c2lnbmF0dXJl';
      await storage.save(jwt);

      expect(await storage.read(), jwt);
    });

    test('save kedua menimpa token lama (refresh)', () async {
      await storage.save('lama.lama.lama');
      await storage.save('baru.baru.baru');

      expect(await storage.read(), 'baru.baru.baru');
      expect(secure.data.length, 1);
    });

    test('clear menghapus token (logout)', () async {
      await storage.save('aaa.bbb.ccc');
      await storage.clear();

      expect(await storage.read(), isNull);
      expect(secure.data, isEmpty);
    });
  });
}