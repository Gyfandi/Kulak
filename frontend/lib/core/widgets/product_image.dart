import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Foto barang, dengan latar krem dan ikon jika foto kosong atau gagal dimuat.
class ProductImage extends StatelessWidget {
  const ProductImage(this.url, {super.key, this.iconSize = 36});

  final String? url;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final url = this.url;
    if (url == null || url.isEmpty) {
      return _placeholder(Icons.inventory_2_outlined);
    }
    return Image.network(
      url,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (context, error, stackTrace) =>
          _placeholder(Icons.broken_image_outlined),
    );
  }

  Widget _placeholder(IconData icon) => ColoredBox(
    color: AppTheme.soft,
    child: Center(
      child: Icon(icon, size: iconSize, color: AppTheme.primary),
    ),
  );
}
