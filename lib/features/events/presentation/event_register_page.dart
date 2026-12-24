import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/validators.dart';
import '../../../core/utils/proof_upload.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/ui.dart';
import '../data/event_repository.dart';

class EventRegisterPage extends ConsumerStatefulWidget {
  const EventRegisterPage({super.key, required this.id});

  final String id;

  @override
  ConsumerState<EventRegisterPage> createState() => _EventRegisterPageState();
}

class _EventRegisterPageState extends ConsumerState<EventRegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _user = Supabase.instance.client.auth.currentUser;
  late final _name = TextEditingController(
      text: _user?.userMetadata?['full_name'] as String?);
  late final _email = TextEditingController(text: _user?.email);
  late final _phone = TextEditingController(
      text: _user?.userMetadata?['phone'] as String?);
  final _notes = TextEditingController();
  bool _agree = false;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    final messenger = ScaffoldMessenger.of(context);
    if (!_formKey.currentState!.validate()) return;
    if (!_agree) {
      messenger.showSnackBar(
          const SnackBar(content: Text('Centang persetujuan dulu')));
      return;
    }
    setState(() => _busy = true);
    final router = GoRouter.of(context);
    try {
      await Supabase.instance.client.rpc<String>('register_event', params: {
        'p_event_id': widget.id,
        'p_name': _name.text,
        'p_email': _email.text,
        'p_phone': _phone.text,
        'p_notes': _notes.text,
      });
      if (!mounted) return;
      ref.invalidate(eventsProvider);
      messenger.showSnackBar(
          const SnackBar(content: Text('Pendaftaran tersimpan')));
      router.go('/home/my-events');
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(friendlyError(e))));
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final event = ref
        .watch(eventsProvider)
        .value
        ?.where((e) => e.id == widget.id)
        .firstOrNull;
    return Scaffold(
      appBar:
          AppBar(centerTitle: true, title: const Text('Formulir Pendaftaran')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            if (event != null)
              Panel(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(event.name),
                  subtitle: Text('${event.date}\nBiaya: ${event.feeText}'),
                ),
              ),
            const SizedBox(height: 12),
            Panel(
              padding: 16,
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    AppTextField(
                      label: 'Nama Lengkap Peserta / Kapten',
                      hint: 'Nama lengkap',
                      controller: _name,
                      validator: Validators.name,
                    ),
                    AppTextField(
                      label: 'Email Aktif',
                      hint: 'nama@email.com',
                      controller: _email,
                      validator: Validators.email,
                      keyboardType: TextInputType.emailAddress,
                    ),
                    AppTextField(
                      label: 'Nomor WhatsApp',
                      hint: '081234567890',
                      controller: _phone,
                      validator: Validators.phone,
                      keyboardType: TextInputType.phone,
                    ),
                    AppTextField(
                      label: 'Nama Tim & Catatan Peserta',
                      hint: 'Boleh dikosongkan',
                      controller: _notes,
                      validator: (_) => null,
                      textInputAction: TextInputAction.done,
                    ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      value: _agree,
                      onChanged: (v) => setState(() => _agree = v ?? false),
                      title: const Text(
                        'Saya menyetujui peraturan dan syarat event SAPULAGA.',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: PrimaryButton(
              label: 'Konfirmasi Pendaftaran', busy: _busy, onPressed: _submit),
        ),
      ),
    );
  }
}
