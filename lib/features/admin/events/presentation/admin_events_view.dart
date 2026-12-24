import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/utils/format.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/ui.dart';
import '../../../events/presentation/event_card.dart';
import '../../shared/admin_data.dart';
import 'event_form_page.dart';

class AdminEventsView extends ConsumerWidget {
  const AdminEventsView({super.key});

  Future<void> _open(BuildContext context, WidgetRef ref,
      [Map<String, dynamic>? event]) async {
    await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => EventFormPage(event: event)));
    if (context.mounted) ref.invalidate(adminEventsProvider);
  }

  Future<void> _delete(
      BuildContext context, WidgetRef ref, Map<String, dynamic> e) async {
    final messenger = ScaffoldMessenger.of(context);
    if (!await confirmDelete(context, e['name'] as String)) return;
    try {
      await db.from('events').delete().eq('id', e['id'] as String);
      showMessage(messenger, 'Event dihapus');
      if (context.mounted) ref.invalidate(adminEventsProvider);
    } catch (error) {
      showMessage(messenger,
          '${saveError(error)}. Jika sudah ada peserta, nonaktifkan saja');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final events = ref.watch(adminEventsProvider);
    return RefreshIndicator(
      onRefresh: () => ref.refresh(adminEventsProvider.future),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Daftar Event',
              style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: () => _open(context, ref),
            icon: const Icon(Icons.add),
            label: const Text('Tambah Event'),
          ),
          const SizedBox(height: 10),
          events.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => MessageView('Event gagal dimuat.',
                onRetry: () => ref.invalidate(adminEventsProvider)),
            data: (list) => Column(
              children: [
                if (list.isEmpty) const MessageView('Belum ada event.'),
                for (final e in list)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Panel(
                      padding: 8,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Poster(e['poster_url'] as String?, height: 110),
                          const SizedBox(height: 8),
                          Text(e['name'] as String,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800)),
                          Text(
                            '${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.parse(e['starts_at'] as String).toLocal())}\n'
                            '${e['location']}\n'
                            '${rupiah(e['fee'] as num)}, kuota ${e['capacity']}'
                            '${e['is_active'] as bool ? '' : ' (nonaktif)'}',
                            style: const TextStyle(fontSize: 12),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton.icon(
                                onPressed: () => _open(context, ref, e),
                                icon: const Icon(Icons.edit_outlined),
                                label: const Text('Edit'),
                              ),
                              TextButton.icon(
                                onPressed: () => _delete(context, ref, e),
                                icon: const Icon(Icons.delete_outline),
                                label: const Text('Hapus'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
