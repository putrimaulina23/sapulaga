import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/widgets/state_views.dart';

final notificationsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  return Supabase.instance.client
      .from('notifications')
      .select()
      .eq('user_id', Supabase.instance.client.auth.currentUser!.id)
      .order('created_at', ascending: false);
});

class NotificationsPage extends ConsumerWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notifikasi')),
      body: ref.watch(notificationsProvider).when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => MessageView('Notifikasi gagal dimuat.',
                onRetry: () => ref.invalidate(notificationsProvider)),
            data: (list) => list.isEmpty
                ? const MessageView('Belum ada notifikasi.')
                : ListView(
                    children: [
                      for (final n in list)
                        ListTile(
                          title: Text(n['title'] as String),
                          subtitle: Text(n['message'] as String),
                        ),
                    ],
                  ),
          ),
    );
  }
}
