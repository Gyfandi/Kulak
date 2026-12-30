import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/responsive_form_container.dart';
import '../../../data/api/api_exception.dart';
import '../../../services/location_service.dart';
import '../../home/data/catalog_repository.dart';
import '../../home/data/catalog_service.dart';

/// Form pasang iklan: kamera (sensor), lokasi (LBS), draf tersimpan (lifecycle).
class SellScreen extends StatefulWidget {
  const SellScreen({super.key});

  @override
  State<SellScreen> createState() => _SellScreenState();
}

class _SellScreenState extends State<SellScreen> with WidgetsBindingObserver {
  final _namaC = TextEditingController();
  final _hargaC = TextEditingController();
  Uint8List? _fotoBytes;
  String _lokasi = 'Lokasi belum diambil';
  double? _lat;
  double? _lng;
  bool _mengirim = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadDraft();
  }

  Future<void> _saveDraft() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('sell_nama', _namaC.text);
    await p.setString('sell_harga', _hargaC.text);
  }

  Future<void> _loadDraft() async {
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _namaC.text = p.getString('sell_nama') ?? '';
      _hargaC.text = p.getString('sell_harga') ?? '';
    });
  }

  Future<void> _clearDraft() async {
    final p = await SharedPreferences.getInstance();
    await p.remove('sell_nama');
    await p.remove('sell_harga');
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden) {
      _saveDraft();
    } else if (state == AppLifecycleState.resumed) {
      _loadDraft();
    }
  }

  Future<void> _ambilFoto() async {
    final foto = await ImagePicker().pickImage(
      source: ImageSource.camera,
      imageQuality: 70,
    );
    if (foto == null) return;
    final bytes = await foto.readAsBytes();
    if (!mounted) return;
    setState(() => _fotoBytes = bytes);
  }

  Future<void> _ambilLokasi() async {
    setState(() => _lokasi = 'Mengambil lokasi...');
    final pos = await LocationService.getPosition();
    if (!mounted) return;
    setState(() {
      if (pos == null) {
        _lokasi = 'Izin lokasi ditolak atau GPS mati';
      } else {
        _lat = pos.latitude;
        _lng = pos.longitude;
        _lokasi =
            'Lat ${pos.latitude.toStringAsFixed(5)}, '
            'Lng ${pos.longitude.toStringAsFixed(5)}';
      }
    });
  }

  void _pesan(String teks) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(teks)));
  }

  Future<void> _simpan() async {
    final nama = _namaC.text.trim();
    final harga = int.tryParse(_hargaC.text.trim());

    if (nama.isEmpty || harga == null || harga < 0) {
      _pesan('Nama wajib diisi dan harga harus angka tanpa titik');
      return;
    }

    setState(() => _mengirim = true);
    try {
      await catalogRepository.createItem(
        name: nama,
        price: harga,
        imageBytes: _fotoBytes,
        latitude: _lat,
        longitude: _lng,
      );
      _namaC.clear();
      _hargaC.clear();
      await _clearDraft();
      if (!mounted) return;
      _pesan('Iklan "$nama" berhasil dipasang');
      if (context.canPop()) context.pop();
    } on ApiException catch (e) {
      if (mounted) _pesan(e.message);
    } on CatalogTimeoutException {
      if (mounted) {
        _pesan('Server lama merespons. Cek "Iklan Saya" sebelum coba lagi.');
      }
    } finally {
      if (mounted) setState(() => _mengirim = false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _namaC.dispose();
    _hargaC.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pasang iklan'), titleSpacing: 0),
      body: ResponsiveFormContainer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _PhotoPicker(bytes: _fotoBytes, onTap: _ambilFoto),
            const SizedBox(height: 12),
            TextField(
              controller: _namaC,
              onChanged: (_) => _saveDraft(),
              decoration: const InputDecoration(hintText: 'Nama barang'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _hargaC,
              onChanged: (_) => _saveDraft(),
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(hintText: 'Harga (Rp)'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _ambilLokasi,
              icon: const Icon(Icons.add_location_alt_outlined, size: 18),
              label: const Text('Ambil lokasi penjual'),
            ),
            const SizedBox(height: 8),
            Text(
              _lokasi,
              style: const TextStyle(color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _mengirim ? null : _simpan,
              child: Text(_mengirim ? 'Mengirim...' : 'Simpan iklan'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kotak foto bergaris putus-putus. Ketuk untuk memotret atau memotret ulang.
class _PhotoPicker extends StatelessWidget {
  const _PhotoPicker({required this.bytes, required this.onTap});

  final Uint8List? bytes;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bytes = this.bytes;
    return Semantics(
      button: true,
      label: bytes == null ? 'Ambil foto barang' : 'Ganti foto barang',
      child: CustomPaint(
        foregroundPainter: const _DashedBorderPainter(),
        child: Material(
          color: AppTheme.soft,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              height: 208,
              child: bytes != null
                  ? Ink.image(image: MemoryImage(bytes), fit: BoxFit.cover)
                  : const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.photo_camera_outlined,
                          size: 40,
                          color: AppTheme.primary,
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Ambil foto barang',
                          style: TextStyle(
                            color: AppTheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppTheme.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(16)),
      );
    for (final metric in path.computeMetrics()) {
      for (var start = 0.0; start < metric.length; start += 10) {
        canvas.drawPath(metric.extractPath(start, start + 6), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) => false;
}
