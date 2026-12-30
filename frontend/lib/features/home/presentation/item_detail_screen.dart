import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/price_tag.dart';
import '../../../core/widgets/product_image.dart';
import '../../../data/api/api_exception.dart';
import '../../favorites/data/favorites_service.dart';
import '../data/catalog_repository.dart';
import '../data/catalog_service.dart';
import '../data/product.dart';
import '../data/seller_contact.dart';

class ItemDetailScreen extends StatefulWidget {
  const ItemDetailScreen({super.key, required this.id});

  final String id;

  @override
  State<ItemDetailScreen> createState() => _ItemDetailScreenState();
}

class _ItemDetailScreenState extends State<ItemDetailScreen> {
  late Future<Product> _productFuture;

  @override
  void initState() {
    super.initState();
    _productFuture = catalogRepository.getProduct(widget.id);
  }

  @override
  void didUpdateWidget(covariant ItemDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id) {
      _productFuture = catalogRepository.getProduct(widget.id);
    }
  }

  Future<void> _reload() async {
    final request = catalogRepository.getProduct(widget.id);
    setState(() {
      _productFuture = request;
    });
    try {
      await request;
    } catch (_) {
      // FutureBuilder renders the error state.
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Product>(
      future: _productFuture,
      builder: (context, snapshot) {
        final product = snapshot.data;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Detail barang'),
            actions: product == null
                ? null
                : [_MoreMenu(product: product)],
          ),
          body: _buildBody(snapshot),
        );
      },
    );
  }

  Widget _buildBody(AsyncSnapshot<Product> snapshot) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const Center(child: CircularProgressIndicator());
    }
    if (snapshot.hasError) {
      return _DetailError(error: snapshot.error, onRetry: _reload);
    }
    return _ProductDetails(product: snapshot.data!);
  }
}

/// Tombol: simpan/hapus barang dari favorit.
class _FavoriteButton extends StatefulWidget {
  const _FavoriteButton({required this.product});

  final Product product;

  @override
  State<_FavoriteButton> createState() => _FavoriteButtonState();
}

class _FavoriteButtonState extends State<_FavoriteButton> {
  @override
  void initState() {
    super.initState();
    // Muat daftar favorit supaya status hati sesuai; kegagalan ditangani saat ditekan.
    favoritesRepository.ensureLoaded().catchError((Object _) {});
  }

  Future<void> _toggle() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final added = await favoritesRepository.toggle(widget.product);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              added ? 'Ditambahkan ke favorit' : 'Dihapus dari favorit',
            ),
          ),
        );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Gagal menyimpan favorit. Coba lagi.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: favoritesRepository,
      builder: (context, _) {
        final isFavorite = favoritesRepository.isFavorite(widget.product.id);
        return OutlinedButton.icon(
          onPressed: _toggle,
          icon: Icon(
            isFavorite ? Icons.favorite : Icons.favorite_border,
            size: 18,
          ),
          label: Text(
            isFavorite ? 'Hapus dari favorit' : 'Simpan ke favorit',
          ),
        );
      },
    );
  }
}

/// Menu titik tiga: laporkan barang.
class _MoreMenu extends StatelessWidget {
  const _MoreMenu({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Menu lainnya',
      onSelected: (value) {
        if (value == 'report') {
          context.push('/report/${product.id}', extra: product.name);
        }
      },
      itemBuilder: (context) => const [
        PopupMenuItem(value: 'report', child: Text('Laporkan barang')),
      ],
    );
  }
}

/// Tombol "Hubungi penjual": pilih telepon atau WhatsApp.
class _ContactButton extends StatelessWidget {
  const _ContactButton({required this.product});

  final Product product;

  Future<void> _open(BuildContext context, Uri uri, String failMessage) async {
    final messenger = ScaffoldMessenger.of(context);
    final opened = await openExternal(uri);
    if (opened) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(failMessage)));
  }

  Future<void> _choose(BuildContext context, String phone) async {
    final message = sellerMessage(product);

    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.call_outlined),
              title: const Text('Telepon'),
              onTap: () => Navigator.of(sheetContext).pop('tel'),
            ),
            ListTile(
              leading: const Icon(Icons.chat_outlined),
              title: const Text('WhatsApp'),
              onTap: () => Navigator.of(sheetContext).pop('wa'),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (choice == null || !context.mounted) return;

    if (choice == 'tel') {
      await _open(
        context,
        telUri(phone),
        'Tidak bisa membuka aplikasi telepon di perangkat ini.',
      );
    } else {
      await _open(
        context,
        whatsappUri(phone, message),
        'WhatsApp tidak bisa dibuka di perangkat ini.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final phone = normalizeIndonesianPhone(product.sellerPhone);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton(
          onPressed: phone == null ? null : () => _choose(context, phone),
          child: const Text('Hubungi penjual'),
        ),
        if (phone == null)
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text(
              'Nomor penjual belum tersedia.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
          ),
      ],
    );
  }
}

class _ProductDetails extends StatelessWidget {
  const _ProductDetails({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          ConstrainedBox(
            // Batasi tinggi foto agar tidak memenuhi layar saat landscape.
            constraints: const BoxConstraints(maxHeight: 360),
            child: AspectRatio(
              aspectRatio: 1.06,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: ProductImage(product.imageUrl, iconSize: 68),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            product.name,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: PriceTag(product.price, large: true),
          ),
          const SizedBox(height: 16),
          Text(
            product.location,
            style: const TextStyle(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 10),
          Text(
            product.description.isEmpty
                ? 'Belum ada deskripsi.'
                : product.description,
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: AppTheme.border),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                _SellerAvatar(product: product),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.sellerName,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const Text('Penjual'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _ContactButton(product: product),
          const SizedBox(height: 12),
          _FavoriteButton(product: product),
        ],
      ),
    );
  }
}

/// Foto penjual; inisial nama jika belum ada foto atau gagal dimuat.
class _SellerAvatar extends StatelessWidget {
  const _SellerAvatar({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final url = product.sellerAvatarUrl;
    final hasPhoto = url != null && url.isNotEmpty;
    final name = product.sellerName;

    return CircleAvatar(
      radius: 22,
      backgroundColor: AppTheme.soft,
      foregroundImage: hasPhoto ? NetworkImage(url) : null,
      onForegroundImageError: hasPhoto ? (_, _) {} : null,
      child: Text(
        name.isNotEmpty ? name[0].toUpperCase() : '?',
        style: const TextStyle(
          fontWeight: FontWeight.w800,
          color: AppTheme.primary,
        ),
      ),
    );
  }
}

class _DetailError extends StatelessWidget {
  const _DetailError({required this.error, required this.onRetry});

  final Object? error;
  final VoidCallback onRetry;

  String get _message {
    if (error is CatalogOfflineException) {
      return 'Kamu sedang offline dan detail barang belum tersimpan.';
    }
    if (error is CatalogTimeoutException) {
      return 'Permintaan melewati batas waktu. Coba lagi.';
    }
    if (error is ApiException) {
      final apiError = error! as ApiException;
      return switch (apiError.statusCode) {
        401 => 'Sesi login berakhir. Silakan login kembali.',
        404 => 'Barang tidak ditemukan atau sudah dihapus.',
        500 => 'Server sedang bermasalah. Coba lagi nanti.',
        _ when apiError.statusCode == null => 'Koneksi atau server tidak merespons. Periksa internet lalu coba lagi.',
        _ => apiError.message,
      };
    }
    return 'Detail barang gagal dimuat.';
  }

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_message, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(onPressed: onRetry, child: const Text('Coba lagi')),
            ],
          ),
        ),
      );
}
