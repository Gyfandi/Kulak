import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/price_tag.dart';
import '../../../core/widgets/product_image.dart';
import '../../../data/api/api_exception.dart';
import '../data/catalog_repository.dart';
import '../data/catalog_service.dart';
import '../data/product.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<List<Product>> _productsFuture;
  final _searchCtrl = TextEditingController();
  String _query = '';

    @override
  void initState() {
    super.initState();
    _productsFuture = catalogRepository.getProducts();
    catalogRepository.itemsChanged.addListener(_reload);
  }

  @override
  void dispose() {
    catalogRepository.itemsChanged.removeListener(_reload);
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final request = catalogRepository.getProducts();
    setState(() {
      _productsFuture = request;
    });
    try {
      await request;
    } catch (_) {
      // FutureBuilder renders the error state, while RefreshIndicator completes.
    }
  }

  /// Cocokkan setiap kata dengan nama, lokasi, atau deskripsi barang.
  List<Product> _filter(List<Product> products) {
    final words = _query.toLowerCase().split(' ').where((w) => w.isNotEmpty);
    return products.where((product) {
      final text =
          '${product.name} ${product.location} ${product.description}'
              .toLowerCase();
      return words.every(text.contains);
    }).toList();
  }

  void _clearSearch() {
    _searchCtrl.clear();
    setState(() => _query = '');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Beranda')),
      body: Column(
        children: [
          const _NetworkStatusBanner(),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: TextField(
              controller: _searchCtrl,
              textInputAction: TextInputAction.search,
              onChanged: (value) => setState(() => _query = value),
              onTapOutside: (_) => FocusScope.of(context).unfocus(),
              decoration: InputDecoration(
                hintText: 'Cari barang atau lokasi',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Hapus pencarian',
                        onPressed: _clearSearch,
                        icon: const Icon(Icons.close),
                      ),
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Product>>(
              future: _productsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 12),
                        Text('Memuat katalog...'),
                      ],
                    ),
                  );
                }

                if (snapshot.hasError) {
                  return _CatalogError(
                    error: snapshot.error,
                    onRetry: () => _reload(),
                  );
                }

                final allProducts = snapshot.data ?? const <Product>[];
                final products = _filter(allProducts);
                if (products.isEmpty) {
                  return RefreshIndicator(
                    onRefresh: _reload,
                    child: ListView(
                      children: [
                        const SizedBox(height: 140),
                        Center(
                          child: Text(
                            allProducts.isEmpty
                                ? 'Belum ada barang yang tersedia.'
                                : 'Tidak ada barang yang cocok.',
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: _reload,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final columns = constraints.maxWidth >= 600 ? 4 : 2;
                      final itemWidth =
                          (constraints.maxWidth - 40 - 14 * (columns - 1)) /
                              columns;
                      // Foto persegi + teks; tinggi teks ikut ukuran font sistem.
                      final textHeight =
                          MediaQuery.textScalerOf(context).scale(68) + 20;
                      return GridView.builder(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
                        physics: const AlwaysScrollableScrollPhysics(),
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        gridDelegate:
                            SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 14,
                          mainAxisExtent: itemWidth + textHeight,
                        ),
                        itemCount: products.length,
                        itemBuilder: (context, index) => _ProductCard(
                          product: products[index],
                          onTap: () =>
                              context.push('/item/${products[index].id}'),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({required this.product, required this.onTap});

  final Product product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: ProductImage(product.imageUrl),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            product.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          PriceTag(product.price),
          const SizedBox(height: 4),
          Text(
            product.location,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _NetworkStatusBanner extends StatelessWidget {
  const _NetworkStatusBanner();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ConnectivityResult>>(
      stream: Connectivity().onConnectivityChanged,
      builder: (context, snapshot) {
        if (!snapshot.hasData || !snapshot.data!.contains(ConnectivityResult.none)) {
          return const SizedBox.shrink();
        }
        return Container(
          width: double.infinity,
          color: Theme.of(context).colorScheme.errorContainer,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          child: const Text('Offline · menampilkan data tersimpan jika tersedia'),
        );
      },
    );
  }
}

class _CatalogError extends StatelessWidget {
  const _CatalogError({required this.error, required this.onRetry});

  final Object? error;
  final VoidCallback onRetry;

  String get _message {
    if (error is CatalogOfflineException) {
      return 'Kamu sedang offline dan belum ada data tersimpan.';
    }
    if (error is CatalogTimeoutException) {
      return 'Permintaan melewati batas waktu. Coba lagi.';
    }
    if (error is ApiException) {
      final apiError = error! as ApiException;
      return switch (apiError.statusCode) {
        401 => 'Sesi login berakhir. Silakan login kembali.',
        404 => 'Barang yang diminta tidak ditemukan.',
        500 => 'Server sedang bermasalah. Coba lagi nanti.',
        _ when apiError.statusCode == null => 'Koneksi atau server tidak merespons. Periksa internet lalu coba lagi.',
        _ => apiError.message,
      };
    }
    if (error is FormatException) return 'Format data katalog dari server belum sesuai.';
    return 'Katalog gagal dimuat. Coba lagi.';
  }

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_outlined, size: 48),
              const SizedBox(height: 12),
              Text(_message, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
}
