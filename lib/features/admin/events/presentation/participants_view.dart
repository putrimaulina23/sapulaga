import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/ui.dart';
import '../../payments/presentation/payments_page.dart';
import '../../shared/admin_data.dart';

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
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('${r['events']?['name']}',
                style: const TextStyle(fontWeight: FontWeight.w800)),
            Text('${r['participant_name']}\n${r['email']}\n${r['phone']}\n'
                '${r['notes']}\nStatus: ${r['status']}'),
            if (payment != null)
              TextButton(
                onPressed: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          VerifyPaymentPage(payment['id'] as String),
                    ),
                  );
                  if (mounted) ref.invalidate(participantsProvider);
                },
                child: const Text('Periksa Bukti Pembayaran'),
              ),
            if (r['status'] == 'menunggu')
              Row(children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _busy ? null : () => _set(id, 'ditolak'),
                    child: const Text('Tolak'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: _busy ? null : () => _set(id, 'dikonfirmasi'),
                    child: const Text('Konfirmasi'),
                  ),
                ),
              ]),
          ],
        ),
      ),
    );
  }
}
