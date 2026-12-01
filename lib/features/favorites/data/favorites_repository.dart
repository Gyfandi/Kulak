
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../../data/api/api_client.dart';
import '../../../data/api/api_exception.dart';
import '../../home/data/product.dart';

/// Favorit menggunakan Laravel sebagai sumber utama dan Hive sebagai cache.
class FavoritesRepository extends ChangeNotifier {
  FavoritesRepository({
    required ApiClient client,
    Future<Box<String>> Function()? openBox,
  })  : _client = client,
        _openBox = openBox ?? _defaultOpenBox;

  final ApiClient _client;
  final Future<Box<String>> Function() _openBox;

  Future<Box<String>>? _boxFuture;
  Future<void>? _loading;
  List<Product> _items = const [];

  List<Product> get items => _items;

  bool isFavorite(int productId) =>
      _items.any((product) => product.id == productId);

  static Future<Box<String>> _defaultOpenBox() async {
    await Hive.initFlutter();
    return Hive.openBox<String>('kulak_favorites');
  }

  Future<Box<String>> _box() async {
    try {
      return await (_boxFuture ??= _openBox());
    } catch (_) {
      _boxFuture = null;
      rethrow;
    }
  }

  /// Memuat favorit dari server. Jika koneksi gagal, gunakan cache Hive.
  Future<void> ensureLoaded() async {
    final pending = _loading ??= _readFromServer();

    try {
      await pending;
    } catch (_) {
      if (identical(_loading, pending)) {
        _loading = null;
      }
      rethrow;
    }
  }

  Future<void> _readFromServer() async {
    try {
      final response = await _client.dio.get<dynamic>('/favorites');
      final payload = response.data;

      if (payload is! Map<String, dynamic> ||
          payload['data'] is! List) {
        throw const FormatException(
          'Format respons favorit tidak sesuai.',
        );
      }

      final products = (payload['data'] as List)
          .whereType<Map<String, dynamic>>()
          .map(Product.fromJson)
          .toList(growable: false);

      _items = products;
      await _writeCache();
      notifyListeners();
    } on DioException catch (error) {
      if (!_isNetworkFailure(error)) {
        throw ApiException.fromDio(error);
      }

      final cached = await _readCache();

      if (cached == null) {
        throw ApiException.fromDio(error);
      }

      _items = cached;
      notifyListeners();
    }
  }

  bool _isNetworkFailure(DioException error) =>
      error.response == null &&
      (error.type == DioExceptionType.connectionError ||
          error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.sendTimeout);

  Future<List<Product>?> _readCache() async {
    try {
      final box = await _box();
      final entries = <({int savedAt, Product product})>[];

      for (final key in box.keys) {
        final raw = box.get(key);
        if (raw == null) continue;

        try {
          final map = jsonDecode(raw) as Map<String, dynamic>;
          entries.add((
            savedAt: (map['saved_at'] as num?)?.toInt() ?? 0,
            product: Product.fromJson(
              map['product'] as Map<String, dynamic>,
            ),
          ));
        } catch (_) {
          // Data cache yang rusak dilewati.
        }
      }

      entries.sort((a, b) => b.savedAt.compareTo(a.savedAt));

      return entries.map((entry) => entry.product).toList();
    } catch (_) {
      return null;
    }
  }

  Future<void> _writeCache() async {
    try {
      final box = await _box();
      await box.clear();

      final now = DateTime.now().millisecondsSinceEpoch;

      for (var index = 0; index < _items.length; index++) {
        final product = _items[index];

        await box.put(
          product.id.toString(),
          jsonEncode({
            'saved_at': now - index,
            'product': product.toJson(),
          }),
        );
      }
    } catch (_) {
      // Kegagalan cache tidak membatalkan respons API yang berhasil.
    }
  }

  /// Menambah atau menghapus favorit melalui API.
  /// Mengembalikan true jika barang sekarang menjadi favorit.
  Future<bool> toggle(Product product) async {
    await ensureLoaded();

    final id = product.id;
    final alreadyFavorite = isFavorite(id);

    if (alreadyFavorite) {
      await _client.dio.delete<dynamic>('/favorites/$id');

      _items = _items
          .where((item) => item.id != id)
          .toList(growable: false);
    } else {
      await _client.dio.post<dynamic>('/favorites/$id');

      _items = [product, ..._items];
    }

    await _writeCache();
    notifyListeners();

    return !alreadyFavorite;
  }
}
