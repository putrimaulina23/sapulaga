import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/validators.dart';
import '../../../core/utils/proof_upload.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/primary_button.dart';
import '../data/profile_repository.dart';

class EditProfilePage extends ConsumerStatefulWidget {
  const EditProfilePage({super.key});

  @override
  ConsumerState<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends ConsumerState<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  bool _filled = false;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _update(Future<Map<String, dynamic>?> Function() data) async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final client = Supabase.instance.client;
    try {
      final values = await data();
      if (values != null) {
        await client
            .from('profiles')
            .update(values)
            .eq('id', client.auth.currentUser!.id);
        messenger.showSnackBar(
            const SnackBar(content: Text('Profil tersimpan')));
        if (mounted) ref.invalidate(profileProvider);
      }
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(friendlyError(e))));
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider).value;
    if (profile != null && !_filled) {
      _filled = true;
      _name.text = profile.name;
      _phone.text = profile.phone;
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profil')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              CircleAvatar(
                radius: 48,
                foregroundImage: profile?.photo == null
                    ? null
                    : NetworkImage(profile!.photo!),
                child: const Icon(Icons.person, size: 48),
              ),
              TextButton(
                onPressed: _busy
                    ? null
                    : () => _update(() async {
                          final path = await pickAndUpload(
                              'profile-images', 'foto');
                          return path == null ? null : {'avatar_url': path};
                        }),
                child: const Text('Ganti Foto'),
              ),
              AppTextField(
                label: 'Nama Lengkap',
                hint: 'Nama',
                controller: _name,
                validator: Validators.name,
              ),
              AppTextField(
                label: 'Nomor Telepon',
                hint: '081234567890',
                controller: _phone,
                validator: Validators.phone,
                keyboardType: TextInputType.phone,
              ),
              PrimaryButton(
                label: 'Simpan',
                busy: _busy,
                onPressed: () {
                  if (!_formKey.currentState!.validate()) return;
                  _update(() async => {
                        'full_name': _name.text.trim(),
                        'phone': _phone.text.trim(),
                      });
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
