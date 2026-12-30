import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../data/report_repository.dart';
import '../data/report_service.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key, required this.productId, this.productName});

  final String productId;
  final String? productName;

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final _detailCtrl = TextEditingController();
  String? _reason;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _detailCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final reason = _reason;
    final detail = _detailCtrl.text.trim();

    if (reason == null) {
      setState(() => _error = 'Pilih alasan laporan terlebih dahulu.');
      return;
    }
    if (reason == ReportRepository.otherReason && detail.isEmpty) {
      setState(() => _error = 'Jelaskan masalahnya pada kolom keterangan.');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    final messenger = ScaffoldMessenger.of(context);
    try {
      await reportRepository.submit(
        productId: widget.productId,
        reason: reason,
        detail: detail,
      );
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(content: Text('Laporan terkirim. Terima kasih.')),
      );
      context.pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Laporan gagal dikirim. Coba lagi.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Laporkan barang'), titleSpacing: 0),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (widget.productName != null) ...[
              Text(
                widget.productName!,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
            const Text(
              'Pilih alasan laporan',
              style: TextStyle(color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 10),
            for (final reason in ReportRepository.reasons)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Semantics(
                  inMutuallyExclusiveGroup: true,
                  checked: _reason == reason,
                  child: ListTile(
                    enabled: !_submitting,
                    selected: _reason == reason,
                    selectedTileColor: AppTheme.unread,
                    tileColor: Colors.white,
                    selectedColor: AppTheme.textPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(
                        color: _reason == reason
                            ? AppTheme.primary
                            : AppTheme.border,
                      ),
                    ),
                    onTap: () => setState(() {
                      _reason = reason;
                      _error = null;
                    }),
                    title: Text(reason, style: const TextStyle(fontSize: 14)),
                    trailing: Icon(
                      _reason == reason
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      color: _reason == reason
                          ? AppTheme.primary
                          : AppTheme.textSecondary,
                    ),
                  ),
                ),
              ),
            TextField(
              controller: _detailCtrl,
              enabled: !_submitting,
              maxLength: 300,
              minLines: 3,
              maxLines: 5,
              decoration: const InputDecoration(
                hintText: 'Keterangan tambahan',
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 4),
              Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _submitting ? null : _submit,
              child: _submitting
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    )
                  : const Text('Kirim laporan'),
            ),
          ],
        ),
      ),
    );
  }
}