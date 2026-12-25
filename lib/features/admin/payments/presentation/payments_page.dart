import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/format.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/ui.dart';
import '../../../payments/data/payment_methods.dart';
import '../../shared/admin_data.dart';
import '../../shared/admin_ui.dart';

final adminPaymentsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  return db
      .from('payments')
      .select('*, orders(order_number, profiles(full_name)), '
          'event_registrations(participant_name, events(name))')
      .order('created_at', ascending: false);
});

const paymentStatusLabels = {
  'menunggu_verifikasi': 'Menunggu',
  'diterima': 'Diterima',
  'ditolak': 'Ditolak',
};

String paymentTitle(Map<String, dynamic> p) {
  final order = p['orders'];
  if (order != null) {
    return '#${order['order_number']}\n${order['profiles']?['full_name']}';
  }
  final r = p['event_registrations'];
  return '${r?['events']?['name']}\n${r?['participant_name']}';
}

class PaymentsPage extends ConsumerWidget {
  const PaymentsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: adminBar('Pembayaran'),
      body: ref.watch(adminPaymentsProvider).when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => MessageView('Data gagal dimuat.',
                onRetry: () => ref.invalidate(adminPaymentsProvider)),
            data: (list) => list.isEmpty
                ? const MessageView('Belum ada pembayaran.')
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      for (final p in list)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Panel(
                            padding: 0,
                            child: ListTile(
                              title: Text(paymentTitle(p)),
                              subtitle: Text(
                                  '${rupiah(p['amount'] as num)}  '
                                  '${paymentStatusLabels[p['status']]}'),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () async {
                                await Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) =>
                                        VerifyPaymentPage(p['id'] as String),
                                  ),
                                );
                                if (context.mounted) {
                                  ref.invalidate(adminPaymentsProvider);
                                }
                              },
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
    );
  }
}

class VerifyPaymentPage extends ConsumerStatefulWidget {
  const VerifyPaymentPage(this.id, {super.key});

  final String id;

  @override
  ConsumerState<VerifyPaymentPage> createState() => _VerifyPaymentPageState();
}

class _VerifyPaymentPageState extends ConsumerState<VerifyPaymentPage> {
  bool _busy = false;
  Future<String>? _proofUrl;

  Future<void> _verify(bool approve, [String? reason]) async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await db.rpc<void>('verify_payment', params: {
        'p_payment_id': widget.id,
        'p_approve': approve,
        'p_reason': reason,
      });
      showMessage(messenger,
          approve ? 'Pembayaran diterima' : 'Pembayaran ditolak');
      navigator.pop();
    } catch (e) {
      showMessage(messenger, saveError(e));
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reject() async {
    var text = '';
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Alasan penolakan'),
        content: TextField(
          autofocus: true,
          onChanged: (v) => text = v,
          decoration: const InputDecoration(hintText: 'Nominal tidak sesuai'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal')),
          TextButton(
              onPressed: () => Navigator.pop(context, text.trim()),
              child: const Text('Tolak')),
        ],
      ),
    );
    if (reason != null && mounted) await _verify(false, reason);
  }

  @override
  Widget build(BuildContext context) {
    final list = ref.watch(adminPaymentsProvider);
    final p = list.value?.where((e) => e['id'] == widget.id).firstOrNull;
    final path = p?['proof_path'] as String?;
    if (path != null) {
      _proofUrl ??=
          db.storage.from('payment-proofs').createSignedUrl(path, 3600);
    }
    return Scaffold(
      appBar: adminBar('Verifikasi Pembayaran'),
      body: p == null
          ? Center(
              child: list.isLoading
                  ? const CircularProgressIndicator()
                  : const MessageView('Pembayaran tidak ditemukan.'),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Panel(
                  padding: 16,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(paymentTitle(p),
                          style:
                              const TextStyle(fontWeight: FontWeight.w800)),
                      const Divider(),
                      InfoRow('Status',
                          paymentStatusLabels[p['status']] ?? '-'),
                      InfoRow('Metode',
                          paymentMethods[p['method']]?.$1 ?? '-'),
                      InfoRow('Nominal Transfer', rupiah(p['amount'] as num),
                          strong: true),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Panel(
                  padding: 16,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SectionTitle(
                          Icons.image_outlined, 'Bukti Pembayaran'),
                      FutureBuilder<String>(
                        future: _proofUrl,
                        builder: (context, snapshot) {
                          if (snapshot.hasData) {
                            return InteractiveViewer(
                                child: Image.network(snapshot.data!,
                                    height: 380,
                                    width: double.infinity,
                                    fit: BoxFit.contain));
                          }
                          return MessageView(snapshot.hasError
                              ? 'Bukti gagal dimuat.'
                              : 'Memuat bukti...');
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
      bottomNavigationBar: p?['status'] != 'menunggu_verifikasi'
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _busy ? null : _reject,
                      child: const Text('Tolak'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: PrimaryButton(
                        label: 'Konfirmasi',
                        busy: _busy,
                        onPressed: () => _verify(true)),
                  ),
                ]),
              ),
            ),
    );
  }
}
