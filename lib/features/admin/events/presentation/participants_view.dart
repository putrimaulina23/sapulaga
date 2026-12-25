import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/ui.dart';
import '../../payments/presentation/payments_page.dart';
import '../../shared/admin_data.dart';
import '../../shared/admin_ui.dart';

final participantsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  return db
      .from('event_registrations')
      .select('*, events(name, fee), payments(*)')
      .order('created_at', ascending: false);
});

class ParticipantsView extends ConsumerStatefulWidget {
  const ParticipantsView({super.key});

  @override
  ConsumerState<ParticipantsView> createState() => _ParticipantsViewState();
}

class _ParticipantsViewState extends ConsumerState<ParticipantsView> {
  bool _busy = false;

  Future<void> _set(String id, String status) async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await db.rpc<void>('set_registration_status',
          params: {'p_id': id, 'p_status': status});
      showMessage(messenger, 'Peserta $status');
      if (mounted) ref.invalidate(participantsProvider);
    } catch (e) {
      showMessage(messenger, saveError(e));
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _delete(String id, String name) async {
    final messenger = ScaffoldMessenger.of(context);
    // data pembayaran peserta ikut terhapus
    if (!await confirmDelete(context, 'Peserta $name dan pembayarannya')) {
      return;
    }
    try {
      await db.from('event_registrations').delete().eq('id', id);
      showMessage(messenger, 'Peserta dihapus');
      if (mounted) ref.invalidate(participantsProvider);
    } catch (e) {
      showMessage(messenger, saveError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(participantsProvider);
    return RefreshIndicator(
      onRefresh: () => ref.refresh(participantsProvider.future),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Peserta Event',
              style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 10),
          data.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => MessageView('Data gagal dimuat.',
                onRetry: () => ref.invalidate(participantsProvider)),
            data: (list) => Column(children: [
              if (list.isEmpty) const MessageView('Belum ada peserta.'),
              for (final r in list) _card(r),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _card(Map<String, dynamic> r) {
    final raw = r['payments'];
    final payment =
        (raw is List ? raw.firstOrNull : raw) as Map<String, dynamic>?;
    final id = r['id'] as String;
    final status = r['status'] as String;
    final notes = r['notes'] as String;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Panel(
        padding: 14,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Expanded(
                child: Text('#EVT-${id.substring(0, 8).toUpperCase()}',
                    style: const TextStyle(fontSize: 12)),
              ),
              Tag(
                switch (status) {
                  'dikonfirmasi' => 'Dikonfirmasi',
                  'ditolak' => 'Ditolak',
                  _ => 'Menunggu',
                },
                statusColor(status),
              ),
            ]),
            const SizedBox(height: 6),
            Text(r['participant_name'] as String,
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w800)),
            Text('${r['events']?['name']}',
                style: const TextStyle(fontSize: 13)),
            const SizedBox(height: 6),
            Text('${r['phone']}\n${r['email']}'
                '${notes.isEmpty ? '' : '\n$notes'}',
                style: const TextStyle(fontSize: 12)),
            const Divider(),
            if (payment != null)
              OutlinedButton.icon(
                onPressed: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          VerifyPaymentPage(payment['id'] as String),
                    ),
                  );
                  if (mounted) ref.invalidate(participantsProvider);
                },
                icon: const Icon(Icons.receipt_long_outlined),
                label: const Text('Periksa Bukti Pembayaran'),
              ),
            if (status == 'menunggu')
              Row(children: [
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                        backgroundColor: Colors.red.shade700),
                    onPressed: _busy ? null : () => _set(id, 'ditolak'),
                    icon: const Icon(Icons.close, size: 18),
                    label: const Text('Tolak'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                        backgroundColor: Colors.green.shade700),
                    onPressed: _busy ? null : () => _set(id, 'dikonfirmasi'),
                    icon: const Icon(Icons.check, size: 18),
                    label: const Text('Konfirmasi'),
                  ),
                ),
              ]),
            TextButton.icon(
              onPressed: _busy
                  ? null
                  : () => _delete(id, r['participant_name'] as String),
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              label: const Text('Hapus Peserta'),
            ),
          ],
        ),
      ),
    );
  }
}
