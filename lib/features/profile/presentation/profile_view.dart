import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/ui.dart';
import '../../auth/data/auth_repository.dart';
import '../data/profile_repository.dart';

class ProfileView extends ConsumerWidget {
  const ProfileView({super.key, required this.onOrders});

  final VoidCallback onOrders;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    final email = Supabase.instance.client.auth.currentUser?.email ?? '';

    Widget menu(IconData icon, String title, VoidCallback onTap) => ListTile(
          leading: Icon(icon, color: AppColors.pinkDark),
          title: Text(title),
          trailing: const Icon(Icons.chevron_right),
          onTap: onTap,
        );

    return profile.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => MessageView('Profil gagal dimuat.',
          onRetry: () => ref.invalidate(profileProvider)),
      data: (p) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Panel(
            padding: 16,
            child: Row(
              children: [
                CircleAvatar(
                  radius: 34,
                  backgroundColor: AppColors.lavender,
                  foregroundImage:
                      p.photo == null ? null : NetworkImage(p.photo!),
                  child: const Icon(Icons.person, size: 34),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.name,
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w800)),
                      Text(email, style: const TextStyle(fontSize: 12)),
                      Text(p.phone, style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Panel(
            padding: 0,
            child: Column(
              children: [
                menu(Icons.edit_outlined, 'Edit Profil', () async {
                  await context.push('/home/edit-profile');
                  if (context.mounted) ref.invalidate(profileProvider);
                }),
                menu(Icons.receipt_long_outlined, 'Pesanan Saya', onOrders),
                menu(Icons.emoji_events_outlined, 'Event Saya',
                    () => context.push('/home/my-events')),
                menu(Icons.settings_outlined, 'Pengaturan Akun',
                    () => context.push('/home/account')),
              ],
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () => ref.read(authRepositoryProvider).signOut(),
            icon: const Icon(Icons.logout),
            label: const Text('Keluar dari Akun'),
          ),
        ],
      ),
    );
  }
}
