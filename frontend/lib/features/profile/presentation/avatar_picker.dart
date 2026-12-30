import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/api/api_exception.dart';
import '../../../data/models/user.dart';
import '../../auth/auth_service.dart';

/// Foto profil bulat dengan tombol kamera. Memilih foto dari galeri lalu
/// langsung mengunggahnya.
class AvatarPicker extends StatefulWidget {
  const AvatarPicker({
    super.key,
    required this.user,
    required this.onChanged,
    this.showLabel = false,
  });

  final User user;
  final ValueChanged<User> onChanged;
  final bool showLabel;

  @override
  State<AvatarPicker> createState() => _AvatarPickerState();
}

class _AvatarPickerState extends State<AvatarPicker> {
  bool _uploading = false;

  Future<void> _pick() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        imageQuality: 80,
      );
      if (file == null || !mounted) return;
      setState(() => _uploading = true);
      final updated = await authApi.uploadAvatar(await file.readAsBytes());
      if (!mounted) return;
      widget.onChanged(updated);
      messenger.showSnackBar(
        const SnackBar(content: Text('Foto profil berhasil diperbarui')),
      );
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Gagal mengganti foto. Coba lagi.')),
      );
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.user.name;
    final url = widget.user.avatarUrl;
    final hasPhoto = url != null && url.isNotEmpty;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox.square(
          dimension: 104,
          child: Stack(
            children: [
              CircleAvatar(
                radius: 52,
                backgroundColor: AppTheme.soft,
                foregroundImage: hasPhoto ? NetworkImage(url) : null,
                onForegroundImageError: hasPhoto ? (_, _) {} : null,
                child: Text(
                  name.isNotEmpty ? name[0].toUpperCase() : '?',
                  style: const TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.primary,
                  ),
                ),
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: IconButton.filled(
                  tooltip: 'Ubah foto profil',
                  onPressed: _uploading ? null : _pick,
                  icon: _uploading
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.photo_camera_outlined, size: 18),
                ),
              ),
            ],
          ),
        ),
        if (widget.showLabel)
          TextButton(
            onPressed: _uploading ? null : _pick,
            child: const Text('Ubah Foto Profil'),
          ),
      ],
    );
  }
}
