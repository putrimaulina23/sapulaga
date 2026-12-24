import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/proof_upload.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/ui.dart';
import '../../payments/data/payment_methods.dart';
import '../../payments/presentation/payment_method_picker.dart';
import '../data/event_repository.dart';
import 'event_card.dart';

class MyEventsPage extends ConsumerStatefulWidget {
  const MyEventsPage({super.key});

  @override
  ConsumerState<MyEventsPage> createState() => _MyEventsPageState();
}

class _MyEventsPageState extends ConsumerState<MyEventsPage> {
  String _method = 'bca';
  bool _busy = false;

  Future<void> _pay(String id) async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final path = await pickAndUpload('payment-proofs', 'event-$id');
      if (path != null) {
        await Supabase.instance.client.rpc<void>('submit_event_payment',
            params: {
              'p_registration_id': id,
              'p_method': _method,
              'p_path': path,
            });
        messenger.showSnackBar(
            const SnackBar(content: Text('Bukti terkirim')));
        if (mounted) ref.invalidate(myRegistrationsProvider);
      }
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(friendlyError(e))));
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(myRegistrationsProvider);
    return Scaffold(
      appBar: AppBar(centerTitle: true, title: const Text('Event Saya')),
      body: data.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => MessageView('Data gagal dimuat.',
            onRetry: () => ref.invalidate(myRegistrationsProvider)),
        data: (list) => list.isEmpty
            ? const MessageView('Anda belum mendaftar event.')
            : RefreshIndicator(
                onRefresh: () => ref.refresh(myRegistrationsProvider.future),
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [for (final r in list) _card(r)],
                ),
              ),
      ),
    );
  }

  Widget _card(Map<String, dynamic> r) {
    final event = r['events'] as Map<String, dynamic>?;
    final raw = r['payments'];
    final payment = (raw is List ? raw.firstOrNull : raw)
        as Map<String, dynamic>?;
    final id = r['id'] as String;
    final fee = (event?['fee'] as num?) ?? 0;
    final needPay = r['status'] == 'menunggu' &&
        fee > 0 &&
        (payment == null || payment['status'] == 'ditolak');
    final (label, color) = switch (r['status']) {
      'dikonfirmasi' => ('Terkonfirmasi', Colors.green.shade700),
      'ditolak' => ('Ditolak', Colors.red.shade700),
      _ => (
          needPay ? 'Menunggu Pembayaran' : 'Menunggu Verifikasi',
          Colors.deepOrange
        ),
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Panel(
        padding: 8,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Poster(event?['poster_url'] as String?, height: 110),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text('#EVT-${id.substring(0, 8).toUpperCase()}',
                      style: const TextStyle(fontSize: 11)),
                ),
                Tag(label, color),
              ],
            ),
            Text(event?['name'] as String? ?? 'Event tidak aktif',
                style: const TextStyle(fontWeight: FontWeight.w800)),
            Text('${r['participant_name']}  ${r['notes']}',
                style: const TextStyle(fontSize: 12)),
            if (payment?['status'] == 'ditolak')
              Text('Bukti ditolak: ${payment?['rejection_reason'] ?? '-'}'),
            if (needPay) ...[
              PaymentMethodPicker(
                value: _method,
                includeCod: false,
                onChanged: (v) => setState(() => _method = v),
              ),
              Text(paymentMethods[_method]!.$2),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: _busy ? null : () => _pay(id),
                child: const Text('Unggah Bukti Pembayaran'),
              ),
            ],
            if (event != null)
              TextButton(
                onPressed: () => context.push('/home/event/${event['id']}'),
                child: const Text('Lihat Detail Event'),
              ),
          ],
        ),
      ),
    );
  }
}
