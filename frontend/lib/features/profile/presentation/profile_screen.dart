import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../data/api/api_exception.dart';
import '../../../data/models/user.dart';
import '../../../core/utils/format.dart';
import '../../auth/auth_service.dart';
import '../../home/data/catalog_service.dart';
import '../../home/data/product.dart';
import 'edit_profile_dialog.dart';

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

  Future<void> _editProfile() async {
    final user = _user;
    if (user == null) return;

    final updated = await showDialog<User>(
      context: context,
      builder: (_) => EditProfileDialog(user: user),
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
        title: const Text('KonfirmasiKeluar'),
        content: const Text('Yakin ingin keluar dari akun ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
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
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Profil'),
              Tab(text: 'Iklan Saya'),
            ],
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
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: SegmentedButton<bool>(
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
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (context, index) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final item = items[index];
                return Card(
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    leading: item.imageUrl == null || item.imageUrl!.isEmpty
                        ? const CircleAvatar(
                            child: Icon(Icons.inventory_2_outlined),
                          )
                        : CircleAvatar(
                            backgroundImage: NetworkImage(item.imageUrl!),
                          ),
                    title: Text(
                      item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      '${formatRupiah(item.price)} · ${item.location}',
                    ),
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
                    onTap: () => context.push('/item/${item.id}'),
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
    final initial = user.name.isNotEmpty ? user.name[0].toUpperCase() : '?';

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Center(
          child: CircleAvatar(
            radius: 40,
            backgroundImage: user.avatarUrl != null
                ? NetworkImage(user.avatarUrl!)
                : null,
            child: user.avatarUrl == null
                ? Text(initial, style: const TextStyle(fontSize: 32))
                : null,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          user.name,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 4),
        Text(
          user.email,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 4),
        Text(
          (user.phone ?? '').isEmpty
              ? 'Nomor telepon belum diisi'
              : user.phone!,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 32),
        OutlinedButton.icon(
          onPressed: _editProfile,
          icon: const Icon(Icons.edit),
          label: const Text('Edit Profil'),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _logout,
          icon: const Icon(Icons.logout),
          label: const Text('Keluar'),
        ),
      ],
    );
  }
}
