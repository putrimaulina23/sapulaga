import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/validators.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/state_views.dart';
import '../../checkout/data/checkout_repository.dart';

class AddressPage extends ConsumerWidget {
  const AddressPage({super.key});

  Future<void> _open(BuildContext context, WidgetRef ref,
      [Map<String, dynamic>? address]) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => AddressForm(address)),
    );
    ref.invalidate(addressesProvider);
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, String id) async {
    final messenger = ScaffoldMessenger.of(context);
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus alamat?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Hapus')),
        ],
      ),
    );
    if (yes != true) return;
    try {
      await Supabase.instance.client.from('addresses').delete().eq('id', id);
      if (context.mounted) ref.invalidate(addressesProvider);
    } catch (_) {
      messenger.showSnackBar(
          const SnackBar(content: Text('Gagal menghapus alamat')));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final addresses = ref.watch(addressesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Alamat Pengiriman')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _open(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Alamat'),
      ),
      body: addresses.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => MessageView('Alamat gagal dimuat.',
            onRetry: () => ref.invalidate(addressesProvider)),
        data: (list) => list.isEmpty
            ? const MessageView('Belum ada alamat.')
            : ListView(
                padding: const EdgeInsets.only(bottom: 88),
                children: [
                  for (final a in list)
                    ListTile(
                      title: Text('${a['recipient_name']} (${a['phone']})'),
                      subtitle: Text('${a['full_address']}, ${a['city']} '
                          '${a['postal_code']}'),
                      onTap: () => _open(context, ref, a),
                      trailing: IconButton(
                        tooltip: 'Hapus',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () =>
                            _delete(context, ref, a['id'] as String),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

class AddressForm extends StatefulWidget {
  const AddressForm(this.address, {super.key});

  final Map<String, dynamic>? address;

  @override
  State<AddressForm> createState() => _AddressFormState();
}

class _AddressFormState extends State<AddressForm> {
  static const _fields = {
    'recipient_name': 'Nama Penerima',
    'phone': 'Nomor Telepon',
    'full_address': 'Alamat Lengkap',
    'city': 'Kota',
    'postal_code': 'Kode Pos',
  };

  final _formKey = GlobalKey<FormState>();
  late final _controllers = {
    for (final key in _fields.keys)
      key: TextEditingController(text: widget.address?[key] as String?),
  };
  bool _busy = false;

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  String? _validate(String key, String? v) {
    final value = v?.trim() ?? '';
    if (key == 'phone') return Validators.phone(value);
    if (key == 'postal_code' && !RegExp(r'^\d{5}$').hasMatch(value)) {
      return 'Kode pos 5 angka';
    }
    return value.isEmpty ? '${_fields[key]} wajib diisi' : null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final client = Supabase.instance.client;
    final data = {
      for (final e in _controllers.entries) e.key: e.value.text.trim(),
    };
    try {
      if (widget.address == null) {
        await client.from('addresses').insert(
            {...data, 'user_id': client.auth.currentUser!.id});
      } else {
        await client
            .from('addresses')
            .update(data)
            .eq('id', widget.address!['id'] as String);
      }
      messenger.showSnackBar(
          const SnackBar(content: Text('Alamat tersimpan')));
      navigator.pop();
    } catch (_) {
      messenger.showSnackBar(
          const SnackBar(content: Text('Gagal menyimpan alamat')));
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: Text(
              widget.address == null ? 'Tambah Alamat' : 'Edit Alamat')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              for (final e in _fields.entries)
                AppTextField(
                  label: e.value,
                  hint: e.value,
                  controller: _controllers[e.key]!,
                  validator: (v) => _validate(e.key, v),
                  keyboardType: e.key == 'phone' || e.key == 'postal_code'
                      ? TextInputType.number
                      : null,
                ),
              PrimaryButton(label: 'Simpan', onPressed: _save, busy: _busy),
            ],
          ),
        ),
      ),
    );
  }
}
