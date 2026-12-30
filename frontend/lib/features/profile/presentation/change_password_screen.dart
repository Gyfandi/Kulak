import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/responsive_form_container.dart';
import '../../../data/api/api_exception.dart';
import '../../auth/auth_service.dart';
import 'labeled_field.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  bool _saving = false;
  String? _error;
  Map<String, List<String>> _fieldErrors = {};

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _fieldErrors = {});
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _saving = true;
      _error = null;
    });

    final messenger = ScaffoldMessenger.of(context);
    try {
      await authApi.changePassword(
        currentPassword: _currentCtrl.text,
        password: _newCtrl.text,
        passwordConfirmation: _confirmCtrl.text,
      );
      messenger.showSnackBar(
        const SnackBar(content: Text('Password berhasil diubah')),
      );
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _fieldErrors = e.fieldErrors;
        _error = e.fieldErrors.isEmpty ? e.message : null;
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ubah Password'), titleSpacing: 0),
      body: ResponsiveFormContainer(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Masukkan password lama dan password baru untuk memperbarui '
                'kata sandi akunmu.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 20),
              LabeledField(
                label: 'Password Lama',
                child: _PasswordField(
                  controller: _currentCtrl,
                  hint: 'Masukkan password lama',
                  errorText: _fieldErrors['current_password']?.first,
                  validator: (v) =>
                      (v ?? '').isEmpty ? 'Password lama wajib diisi' : null,
                ),
              ),
              LabeledField(
                label: 'Password Baru',
                child: _PasswordField(
                  controller: _newCtrl,
                  hint: 'Masukkan password baru',
                  errorText: _fieldErrors['password']?.first,
                  validator: (v) {
                    final value = v ?? '';
                    if (value.length < 8) return 'Minimal 8 karakter';
                    if (!value.contains(RegExp('[A-Za-z]')) ||
                        !value.contains(RegExp('[0-9]'))) {
                      return 'Harus mengandung huruf dan angka';
                    }
                    if (value == _currentCtrl.text) {
                      return 'Harus berbeda dari password lama';
                    }
                    return null;
                  },
                ),
              ),
              Container(
                padding: const EdgeInsets.all(14),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: AppTheme.unread,
                  border: Border.all(color: AppTheme.border),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Text(
                  'Ketentuan password:\n'
                  '• Minimal 8 karakter\n'
                  '• Mengandung huruf dan angka\n'
                  '• Disarankan memakai simbol (@, #, !)',
                  style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                ),
              ),
              LabeledField(
                label: 'Konfirmasi Password Baru',
                child: _PasswordField(
                  controller: _confirmCtrl,
                  hint: 'Ulangi password baru',
                  validator: (v) =>
                      v != _newCtrl.text ? 'Konfirmasi tidak sama' : null,
                ),
              ),
              if (_error != null) ...[
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                const SizedBox(height: 12),
              ],
              FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Simpan Password'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PasswordField extends StatefulWidget {
  const _PasswordField({
    required this.controller,
    required this.hint,
    required this.validator,
    this.errorText,
  });

  final TextEditingController controller;
  final String hint;
  final FormFieldValidator<String> validator;
  final String? errorText;

  @override
  State<_PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<_PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      obscureText: _hidden,
      validator: widget.validator,
      decoration: InputDecoration(
        hintText: widget.hint,
        errorText: widget.errorText,
        prefixIcon: const Icon(Icons.lock_outline),
        suffixIcon: IconButton(
          tooltip: _hidden ? 'Tampilkan password' : 'Sembunyikan password',
          onPressed: () => setState(() => _hidden = !_hidden),
          icon: Icon(
            _hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined,
          ),
        ),
      ),
    );
  }
}
