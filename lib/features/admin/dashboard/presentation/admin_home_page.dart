import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/ui.dart';
import '../../../auth/data/auth_repository.dart';
import '../../../profile/presentation/edit_profile_page.dart';
import '../../events/presentation/admin_events_view.dart';
import '../../events/presentation/participants_view.dart';
import '../../orders/presentation/admin_orders_view.dart';
import '../../payments/presentation/payments_page.dart';
import '../../products/presentation/admin_products_view.dart';
import '../../reports/presentation/report_page.dart';
import '../../shared/admin_data.dart';
import '../../shared/sales_data.dart';

class AdminHomePage extends ConsumerStatefulWidget {
  const AdminHomePage({super.key});

  @override
  ConsumerState<AdminHomePage> createState() => _AdminHomePageState();
}

class _AdminHomePageState extends ConsumerState<AdminHomePage> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        foregroundColor: AppColors.white,
        title: Row(children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(8),
            ),
            child:
                Image.asset('assets/images/logo_sapulaga.png', height: 30),
          ),
          const SizedBox(width: 8),
          const Flexible(
            child: Text('SAPULAGA Admin', style: TextStyle(fontSize: 16)),
          ),
        ]),
        actions: [
          IconButton(
            tooltip: 'Profil admin',
            icon: const Icon(Icons.person_outline),
            onPressed: () => _open(const EditProfilePage()),
          ),
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(authRepositoryProvider).signOut(),
          ),
        ],
      ),
      body: switch (_tab) {
        0 => _dashboard(),
        1 => const AdminProductsView(),
        2 => const AdminEventsView(),
        3 => const AdminOrdersView(),
        _ => const ParticipantsView(),
      },
      bottomNavigationBar: NavigationBar(
        backgroundColor: AppColors.white,
        indicatorColor: AppColors.lavender,
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.dashboard_outlined), label: 'Dashboard'),
          NavigationDestination(
              icon: Icon(Icons.inventory_2_outlined), label: 'Produk'),
          NavigationDestination(
              icon: Icon(Icons.emoji_events_outlined), label: 'Event'),
          NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined), label: 'Pesanan'),
          NavigationDestination(
              icon: Icon(Icons.how_to_reg_outlined), label: 'Peserta'),
        ],
      ),
    );
  }

  Future<void> _open(Widget page) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => page));
    if (mounted) {
      ref.invalidate(adminStatsProvider);
      ref.invalidate(salesProvider);
    }
  }

  Widget _dashboard() {
    final stats = ref.watch(adminStatsProvider);
    return RefreshIndicator(
      onRefresh: () {
        ref.invalidate(salesProvider);
        return ref.refresh(adminStatsProvider.future);
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Selamat Datang, Admin!',
              style: Theme.of(context).textTheme.headlineMedium),
          const Text('Ringkasan toko dan pendaftaran event.'),
          const SizedBox(height: 14),
          Panel(
            padding: 16,
            child: Text(
              'Total Pendapatan\n${switch (ref.watch(salesProvider).value) {
                null => '...',
                final list => rupiah(
                    list.fold<num>(0, (sum, s) => sum + s.amount)),
              }}',
              style: const TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(spacing: 8, children: [
            FilledButton.icon(
              onPressed: () => _open(const PaymentsPage()),
              icon: const Icon(Icons.verified_outlined),
              label: const Text('Verifikasi Pembayaran'),
            ),
            OutlinedButton.icon(
              onPressed: () => _open(const ReportPage()),
              icon: const Icon(Icons.bar_chart),
              label: const Text('Laporan Penjualan'),
            ),
          ]),
          const SizedBox(height: 10),
          stats.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => MessageView('Data gagal dimuat.',
                onRetry: () => ref.invalidate(adminStatsProvider)),
            data: (s) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(children: [
                  _stat('Total Produk', s.counts[0],
                      Icons.inventory_2_outlined),
                  const SizedBox(width: 10),
                  _stat('Total Pengguna', s.counts[1], Icons.people_outline),
                ]),
                const SizedBox(height: 10),
                Row(children: [
                  _stat('Total Pesanan', s.counts[2],
                      Icons.shopping_bag_outlined),
                  const SizedBox(width: 10),
                  _stat('Total Event', s.counts[3],
                      Icons.emoji_events_outlined),
                ]),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.navy,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    'Total Pendaftaran Event\n${s.counts[4]} Peserta',
                    style: const TextStyle(
                        color: AppColors.white, fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(height: 16),
                Text('Pesanan Terbaru',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                if (s.orders.isEmpty) const Text('Belum ada pesanan.'),
                for (final o in s.orders)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Panel(
                      child: Row(children: [
                        Expanded(
                          child: Text('#${o['order_number']}\n'
                              '${rupiah(o['total'] as num)}'),
                        ),
                        Tag(
                          (o['status'] as String).replaceAll('_', ' '),
                          AppColors.pinkDark,
                        ),
                      ]),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, int value, IconData icon) => Expanded(
        child: Panel(
          padding: 14,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: AppColors.pinkDark),
              Text(label, style: const TextStyle(fontSize: 12)),
              Text('$value',
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w800)),
            ],
          ),
        ),
      );
}
