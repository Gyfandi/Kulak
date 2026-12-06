import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:kulak/data/api/api_client.dart';
import 'package:kulak/data/storage/token_storage.dart';

/// Kunci tempat TokenStorage menyimpan JWT. Ditulis ulang di sini dengan sengaja:
/// kalau kunci di TokenStorage diganti, tes yang memakai konstanta ini ikut gagal.
const tokenKey = 'auth_token';

/// Secure storage palsu: data di memori, tanpa platform channel.
class FakeSecureStorage implements FlutterSecureStorage {
  final Map<String, String> data = {};

  @override
  dynamic noSuchMethod(Invocation invocation) {
    final args = invocation.namedArguments;
    if (invocation.memberName == #write) {
      final key = args[#key] as String;
      final value = args[#value] as String?;
      if (value == null) {
        data.remove(key);
      } else {
        data[key] = value;
      }
      return Future<void>.value();
    }
    if (invocation.memberName == #read) {
      return Future<String?>.value(data[args[#key] as String]);
    }
    if (invocation.memberName == #delete) {
      data.remove(args[#key] as String);
      return Future<void>.value();
    }
    return super.noSuchMethod(invocation);
  }
}

/// Catatan satu request yang diterima server palsu.
class RecordedRequest {
  RecordedRequest(this.method, this.path, this.authorization);

  final String method;
  final String path;
  final String? authorization;

  @override
  String toString() => '$method $path [$authorization]';
}

typedef FakeHandler = FutureOr<ResponseBody> Function(RequestOptions options);

/// Pengganti jaringan: setiap request dijawab oleh [handler] dan dicatat.
class FakeServer implements HttpClientAdapter {
  FakeServer(this.handler);

  final FakeHandler handler;
  final List<RecordedRequest> requests = [];

  int count(String path) => requests.where((r) => r.path == path).length;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(RecordedRequest(
      options.method,
      options.path,
      options.headers['Authorization'] as String?,
    ));
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody jsonResponse(int status, Map<String, dynamic> body) {
  return ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

/// Bentuk response login/register/refresh dari backend (jwt-auth).
Map<String, dynamic> tokenBody(String token, {String email = 'uji@kulak.test'}) => {
      'access_token': token,
      'token_type': 'bearer',
      'expires_in': 3600,
      'user': {'id': 1, 'name': 'Penguji', 'email': email},
    };

/// Merangkai ApiClient + penyimpanan palsu + server palsu untuk satu tes.
class Harness {
  Harness(FakeHandler handler, {String? token}) {
    server = FakeServer(handler);
    storage = TokenStorage(secure);
    client = ApiClient(
      tokenStorage: storage,
      baseUrl: 'http://test.local/api',
      httpClientAdapter: server,
      onUnauthorized: () => unauthorizedCount++,
    );
    if (token != null) secure.data[tokenKey] = token;
  }

  final FakeSecureStorage secure = FakeSecureStorage();
  late final FakeServer server;
  late final TokenStorage storage;
  late final ApiClient client;

  /// Berapa kali aplikasi diminta mengarahkan pengguna ke layar login.
  int unauthorizedCount = 0;
}