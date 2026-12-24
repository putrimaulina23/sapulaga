import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/validators.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/primary_button.dart';
import '../../auth/data/auth_repository.dart';

class AccountPage extends ConsumerStatefulWidget {
  const AccountPage({super.key});

  @override
  ConsumerState<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends ConsumerState<AccountPage> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(authRepositoryProvider).updatePassword(_password.text);
      _password.clear();
      messenger.showSnackBar(
          const SnackBar(content: Text('Kata sandi diubah')));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(errorMessage(e))));
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan Akun')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ListTile(
            leading: const Icon(Icons.location_on_outlined),
            title: const Text('Alamat Pengiriman'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/home/address'),
          ),
          const Divider(),
          Form(
            key: _formKey,
            child: AppTextField(
              label: 'Kata Sandi Baru',
              hint: 'Minimal 8 karakter',
              controller: _password,
              validator: Validators.newPassword,
              isPassword: true,
              textInputAction: TextInputAction.done,
            ),
          ),
          PrimaryButton(
              label: 'Ubah Kata Sandi', busy: _busy, onPressed: _save),
        ],
      ),
    );
  }
}
