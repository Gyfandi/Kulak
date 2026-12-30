import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../data/api/api_exception.dart';
import '../../../data/models/user.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/product_row.dart';
import '../../auth/auth_service.dart';
import '../../home/data/catalog_service.dart';
import '../../home/data/product.dart';
import 'avatar_picker.dart';
import 'change_password_screen.dart';
import 'edit_profile_screen.dart';

// Tab Iklan Saya memakai endpoint GET /items/mine dari backend.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  User? _user;
  bool _loading = true;
  String? _error;
  bool _showSold = false;
  late Future<List<Product>> _myItemsFuture;

    @override
  void initState() {
    super.initState();
    _loadProfile();
    _myItemsFuture = catalogRepository.getMyItems();
    catalogRepository.itemsChanged.addListener(_reloadMyItems);
  }

  @override
  void dispose() {
    catalogRepository.itemsChanged.removeListener(_reloadMyItems);
    super.dispose();
  }

  Future<void> _reloadMyItems() async {
    final request = catalogRepository.getMyItems();
    setState(() {
      _myItemsFuture = request;
    });
    try {
      await request;
    } catch (_) {
      // FutureBuilder renders the error state.
    }
  }

  Future<void> _onItemAction(Product item, String action) async {
    if (action == 'delete') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Hapus iklan?'),
          content: Text('"${item.name}" akan dihapus permanen.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(88, 44)),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Hapus'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }

    final messenger = ScaffoldMessenger.of(context);
    try {
      if (action == 'delete') {
        await catalogRepository.deleteItem(item.id);
      } else {
        await catalogRepository.setItemStatus(item.id, action);
      }
      messenger.showSnackBar(
        const SnackBar(content: Text('Iklan berhasil diperbarui')),
      );
    } catch (e) {
      debugPrint('IKLAN ERROR: $e');
      messenger.showSnackBar(
        const SnackBar(content: Text('Gagal memproses iklan. Coba lagi.')),
      );
    }
  }

  Future<void> _loadProfile() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final user = await authApi.getMe();
      if (!mounted) return;
      setState(() => _user = user);
    } on ApiException catch (e) {
      debugPrint('PROFIL API ERROR: $e');
      if (!mounted) return;
      if (e.statusCode == 401) {
        context.go('/login');
        return;
      }
      setState(() => _error = e.message);
    } catch (e, s) {
      debugPrint('PROFIL ERROR: $e\n$s');
      if (!mounted) return;
      setState(() => _error = 'Terjadi kesalahan. Coba lagi.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _setUser(User user) {
    if (mounted) setState(() => _user = user);
  }

  void _changePassword() {
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(builder: (_) => const ChangePasswordScreen()),
    );
  }

  Future<void> _editProfile() async {
    final user = _user;
    if (user == null) return;

    final updated = await Navigator.of(context, rootNavigator: true).push<User>(
      MaterialPageRoute(
        builder: (_) => EditProfileScreen(
          user: user,
          onAvatarChanged: _setUser,
        ),
      ),
    );
    if (updated == null || !mounted) return;

    setState(() => _user = updated);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Profil berhasil diperbarui')));
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konfirmasi Keluar'),
        content: const Text('Yakin ingin keluar dari akun ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(88, 44)),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Ya, Keluar'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await authApi.logout();
    if (!mounted) return;
    context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Profil'),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(56),
            child: Container(
              height: 46,
              margin: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppTheme.soft,
                borderRadius: BorderRadius.circular(14),
              ),
              child: TabBar(
                dividerColor: Colors.transparent,
                indicatorSize: TabBarIndicatorSize.tab,
                indicator: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(11),
                ),
                splashBorderRadius: BorderRadius.circular(11),
                labelColor: AppTheme.primary,
                unselectedLabelColor: AppTheme.textPrimary,
                labelStyle: const TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontWeight: FontWeight.w700,
                ),
                tabs: const [
                  Tab(text: 'Profil'),
                  Tab(text: 'Iklan Saya'),
                ],
              ),
            ),
          ),
        ),
        body: TabBarView(
          children: [_buildProfileTab(context), _buildMyItemsTab()],
        ),
      ),
    );
  }

  Widget _buildMyItemsTab() {
    return FutureBuilder<List<Product>>(
      future: _myItemsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Iklan gagal dimuat. Coba lagi.'),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _reloadMyItems,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Coba lagi'),
                  ),
                ],
              ),
            ),
          );
        }
        final items = (snapshot.data ?? const <Product>[])
            .where((item) => item.isSold == _showSold)
            .toList();
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
              child: SegmentedButton<bool>(
                showSelectedIcon: false,
                style: SegmentedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  selectedBackgroundColor: AppTheme.soft,
                  selectedForegroundColor: AppTheme.primary,
                  side: const BorderSide(color: AppTheme.border),
                ),
                segments: const [
                  ButtonSegment(value: false, label: Text('Aktif')),
                  ButtonSegment(value: true, label: Text('Terjual')),
                ],
                selected: {_showSold},
                onSelectionChanged: (value) =>
                    setState(() => _showSold = value.first),
              ),
            ),
            Expanded(child: _buildMyItemsList(items)),
          ],
        );
      },
    );
  }

  Widget _buildMyItemsList(List<Product> items) {
    return RefreshIndicator(
      onRefresh: _reloadMyItems,
      child: items.isEmpty
          ? ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Text(
                  _showSold
                      ? 'Belum ada iklan terjual.'
                      : 'Tidak ada iklan aktif.',
                  textAlign: TextAlign.center,
                ),
              ],
            )
          : ListView.separated(
              padding: const EdgeInsets.only(bottom: 96),
              itemCount: items.length,
              separatorBuilder: (context, index) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final item = items[index];
                return ProductRow(
                  product: item,
                  onTap: () => context.push('/item/${item.id}'),
                  trailing: PopupMenuButton<String>(
                    onSelected: (action) => _onItemAction(item, action),
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: item.isSold ? 'active' : 'sold',
                        child: Text(
                          item.isSold ? 'Aktifkan lagi' : 'Tandai terjual',
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Text('Hapus iklan'),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }

  Widget _buildProfileTab(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: _loadProfile,
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }

    final user = _user!;
    final phone = user.phone ?? '';
    final joined = user.createdAt;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 96),
      children: [
        Center(child: AvatarPicker(user: user, onChanged: _setUser)),
        const SizedBox(height: 14),
        Text(
          user.name,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
        ),
        Text(
          user.email,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppTheme.textSecondary),
        ),
        const SizedBox(height: 10),
        // Akun yang diblokir ditolak server, jadi yang tampil pasti aktif.
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFFDCFCE7),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              '✓ Akun Aktif',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Color(0xFF166534),
              ),
            ),
          ),
        ),
        const _SectionTitle('Informasi Pribadi'),
        _SectionCard(
          children: [
            _InfoTile(Icons.person_outline, 'Nama Lengkap', user.name),
            _InfoTile(Icons.mail_outline, 'Email', user.email),
            _InfoTile(
              Icons.phone_outlined,
              'Nomor Telepon',
              phone.isEmpty ? 'Belum diisi' : phone,
            ),
            _InfoTile(
              Icons.calendar_today_outlined,
              'Tanggal Bergabung',
              joined == null ? '-' : formatDate(joined.toLocal()),
            ),
          ],
        ),
        const _SectionTitle('Pengaturan Akun'),
        _SectionCard(
          children: [
            _ActionTile(Icons.edit_outlined, 'Edit Profil', _editProfile),
            _ActionTile(Icons.lock_outline, 'Ubah Password', _changePassword),
            _ActionTile(Icons.logout, 'Keluar', _logout),
          ],
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 10),
        child: Text(
          text,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
      );
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppTheme.border),
        ),
        child: Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const Divider(height: 1),
              children[i],
            ],
          ],
        ),
      );
}

class _InfoTile extends StatelessWidget {
  const _InfoTile(this.icon, this.label, this.value);

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => ListTile(
        leading: Icon(icon),
        title: Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
        ),
        subtitle: Text(
          value,
          style: const TextStyle(fontSize: 14, color: AppTheme.textPrimary),
        ),
      );
}

class _ActionTile extends StatelessWidget {
  const _ActionTile(this.icon, this.label, this.onTap);

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
        leading: Icon(icon, color: AppTheme.primary),
        title: Text(label),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      );
}
