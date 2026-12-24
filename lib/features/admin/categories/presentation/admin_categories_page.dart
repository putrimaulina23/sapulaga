import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/state_views.dart';
import '../../shared/admin_data.dart';

class AdminCategoriesPage extends ConsumerWidget {
  const AdminCategoriesPage({super.key});

  Future<void> _edit(BuildContext context, WidgetRef ref,
      [Map<String, dynamic>? category]) async {
    final messenger = ScaffoldMessenger.of(context);
    var name = category?['name'] as String? ?? '';
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(category == null ? 'Tambah Kategori' : 'Edit Kategori'),
        content: TextFormField(
          initialValue: name,
          autofocus: true,
          onChanged: (v) => name = v,
          decoration: const InputDecoration(hintText: 'Nama kategori'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal')),
          TextButton(
              onPressed: () => Navigator.pop(context, name.trim()),
              child: const Text('Simpan')),
        ],
      ),
    );
    if (result == null) return;
    if (result.length < 3) {
      showMessage(messenger, 'Nama kategori minimal 3 huruf');
      return;
    }
    try {
      if (category == null) {
        await db.from('categories').insert({'name': result});
      } else {
        await db
            .from('categories')
            .update({'name': result}).eq('id', category['id'] as String);
      }
      showMessage(messenger, 'Kategori tersimpan');
      if (context.mounted) ref.invalidate(adminCategoriesProvider);
    } catch (e) {
      showMessage(messenger, saveError(e));
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref,
      Map<String, dynamic> category) async {
    final messenger = ScaffoldMessenger.of(context);
    if (!await confirmDelete(context, category['name'] as String)) return;
    try {
      await db.from('categories').delete().eq('id', category['id'] as String);
      showMessage(messenger, 'Kategori dihapus');
      if (context.mounted) ref.invalidate(adminCategoriesProvider);
    } catch (e) {
      showMessage(messenger, saveError(e));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kelola Kategori')),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Tambah kategori',
        onPressed: () => _edit(context, ref),
        child: const Icon(Icons.add),
      ),
      body: ref.watch(adminCategoriesProvider).when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => MessageView('Kategori gagal dimuat.',
                onRetry: () => ref.invalidate(adminCategoriesProvider)),
            data: (list) => list.isEmpty
                ? const MessageView('Belum ada kategori.')
                : ListView(
                    padding: const EdgeInsets.only(bottom: 88),
                    children: [
                      for (final c in list)
                        ListTile(
                          title: Text(c['name'] as String),
                          onTap: () => _edit(context, ref, c),
                          trailing: IconButton(
                            tooltip: 'Hapus',
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => _delete(context, ref, c),
                          ),
                        ),
                    ],
                  ),
          ),
    );
  }
}
