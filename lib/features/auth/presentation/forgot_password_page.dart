import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/validators.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/primary_button.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _send() {
    if (!_formKey.currentState!.validate()) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Form valid. Pengiriman email dibuat di Fase 2.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.softWhite,
        centerTitle: true,
        title: Image.asset('assets/images/logo_sapulaga.png', height: 44),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                const CircleAvatar(
                  radius: 32,
                  backgroundColor: AppColors.lavender,
                  child: Icon(Icons.lock_reset, color: AppColors.pinkDark),
                ),
                const SizedBox(height: 16),
                Text(
                  'Lupa Kata Sandi?',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Masukkan email terdaftar untuk menerima tautan pengaturan '
                  'ulang kata sandi.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.greyText),
                ),
                const SizedBox(height: 24),
                AppTextField(
                  label: 'Email Terdaftar',
                  hint: 'nama@email.com',
                  icon: Icons.mail_outline,
                  controller: _email,
                  validator: Validators.email,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.done,
                ),
                PrimaryButton(label: 'Kirim Tautan Pemulihan', onPressed: _send),
                TextButton(
                  onPressed: () => context.pop(),
                  child: const Text('Kembali ke Halaman Masuk'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
