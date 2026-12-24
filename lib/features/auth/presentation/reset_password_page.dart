import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/validators.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/primary_button.dart';
import '../data/auth_controller.dart';
import '../data/auth_repository.dart';

class ResetPasswordPage extends ConsumerStatefulWidget {
  const ResetPasswordPage({super.key});

  @override
  ConsumerState<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends ConsumerState<ResetPasswordPage> {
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
    final auth = ref.read(authControllerProvider);
    try {
      await ref.read(authRepositoryProvider).updatePassword(_password.text);
      messenger.showSnackBar(
        const SnackBar(content: Text('Kata sandi berhasil diubah')),
      );
      auth.finishRecovery();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(errorMessage(e))));
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kata Sandi Baru')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              AppTextField(
                label: 'Kata Sandi Baru',
                hint: 'Minimal 8 karakter',
                icon: Icons.lock_outline,
                controller: _password,
                validator: Validators.newPassword,
                isPassword: true,
                textInputAction: TextInputAction.done,
              ),
              PrimaryButton(label: 'Simpan', onPressed: _save, busy: _busy),
            ],
          ),
        ),
      ),
    );
  }
}
