import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/validators.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/primary_button.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  void _register() {
    if (!_formKey.currentState!.validate()) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Form valid. Pendaftaran Supabase dibuat di Fase 2.'),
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
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Buat Akun SAPULAGA',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 6),
              const Text(
                'Daftar untuk belanja perlengkapan olahraga dan mengikuti '
                'turnamen resmi.',
                style: TextStyle(color: AppColors.greyText),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  border: Border.all(color: AppColors.border),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      AppTextField(
                        label: 'Nama Lengkap',
                        hint: 'Contoh: Andi Pratama',
                        controller: _name,
                        validator: Validators.name,
                      ),
                      AppTextField(
                        label: 'Email',
                        hint: 'andi@email.com',
                        icon: Icons.mail_outline,
                        controller: _email,
                        validator: Validators.email,
                        keyboardType: TextInputType.emailAddress,
                      ),
                      AppTextField(
                        label: 'Nomor Telepon',
                        hint: '081234567890',
                        icon: Icons.phone_outlined,
                        controller: _phone,
                        validator: Validators.phone,
                        keyboardType: TextInputType.phone,
                      ),
                      AppTextField(
                        label: 'Kata Sandi',
                        hint: 'Minimal 8 karakter',
                        icon: Icons.lock_outline,
                        controller: _password,
                        validator: Validators.newPassword,
                        isPassword: true,
                      ),
                      AppTextField(
                        label: 'Konfirmasi Kata Sandi',
                        hint: 'Ulangi kata sandi',
                        icon: Icons.verified_user_outlined,
                        controller: _confirm,
                        validator: (v) => v != _password.text || v!.isEmpty
                            ? 'Kata sandi tidak sama'
                            : null,
                        isPassword: true,
                        textInputAction: TextInputAction.done,
                      ),
                      const SizedBox(height: 6),
                      PrimaryButton(
                        label: 'Daftar Sekarang',
                        onPressed: _register,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: TextButton(
                  onPressed: () => context.pop(),
                  child: const Text('Sudah punya akun? Masuk di sini'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
