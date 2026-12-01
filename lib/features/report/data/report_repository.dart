
import '../../../data/api/api_client.dart';

/// Mengirim laporan barang ke backend Laravel.
class ReportRepository {
  const ReportRepository({required ApiClient client})
      : _client = client;

  final ApiClient _client;

  static const reasons = <String>[
    'Penipuan atau barang palsu',
    'Barang terlarang',
    'Informasi tidak sesuai',
    'Spam atau iklan ganda',
    'Lainnya',
  ];

  static const otherReason = 'Lainnya';

  Future<void> submit({
    required String productId,
    required String reason,
    String detail = '',
  }) async {
    final id = int.tryParse(productId);

    if (id == null || id <= 0) {
      throw ArgumentError('ID barang tidak valid.');
    }

    await _client.dio.post(
      '/reports/$id',
      data: {
        'reason': reason,
        if (detail.trim().isNotEmpty) 'detail': detail.trim(),
      },
    );
  }
}
