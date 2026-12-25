import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/ui.dart';
import '../../shared/sales_data.dart';

class ReportPage extends ConsumerStatefulWidget {
  const ReportPage({super.key});

  @override
  ConsumerState<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends ConsumerState<ReportPage> {
  bool _monthly = false;
  DateTimeRange? _range;

  Future<void> _pickRange() async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2025),
      lastDate: DateTime(2035),
      initialDateRange: _range,
    );
    if (range != null && mounted) setState(() => _range = range);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Laporan Penjualan')),
      body: ref.watch(salesProvider).when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => MessageView('Laporan gagal dimuat.',
                onRetry: () => ref.invalidate(salesProvider)),
            data: (all) {
              final range = _range;
              final sales = range == null
                  ? all
                  : all
                      .where((s) =>
                          !s.date.isBefore(range.start) &&
                          s.date.isBefore(
                              range.end.add(const Duration(days: 1))))
                      .toList();
              final format = DateFormat(_monthly ? 'MM/yyyy' : 'dd/MM');
              final groups = <String, num>{};
              for (final s in sales.reversed) {
                final key = format.format(s.date);
                groups[key] = (groups[key] ?? 0) + s.amount;
              }
              final bars = groups.entries.toList();
              final shown =
                  bars.length > 7 ? bars.sublist(bars.length - 7) : bars;
              final max = shown.fold<num>(
                  1, (m, e) => e.value > m ? e.value : m);
              final total = sales.fold<num>(0, (sum, s) => sum + s.amount);

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Wrap(children: [
                    Pill(
                        label: 'Harian',
                        selected: !_monthly,
                        onTap: () => setState(() => _monthly = false)),
                    Pill(
                        label: 'Bulanan',
                        selected: _monthly,
                        onTap: () => setState(() => _monthly = true)),
                  ]),
                  OutlinedButton.icon(
                    onPressed: _pickRange,
                    icon: const Icon(Icons.date_range),
                    label: Text(range == null
                        ? 'Semua tanggal'
                        : '${DateFormat('dd/MM/yyyy').format(range.start)} - '
                            '${DateFormat('dd/MM/yyyy').format(range.end)}'),
                  ),
                  if (range != null)
                    TextButton(
                      onPressed: () => setState(() => _range = null),
                      child: const Text('Hapus filter'),
                    ),
                  Panel(
                    padding: 16,
                    child: Text(
                      'Total Pendapatan\n${rupiah(total)}\n'
                      '${sales.length} transaksi',
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Panel(
                    child: shown.isEmpty
                        ? const MessageView('Belum ada penjualan.')
                        : SizedBox(
                            height: 180,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                for (final b in shown)
                                  Expanded(
                                    child: Tooltip(
                                      message: rupiah(b.value),
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.end,
                                        children: [
                                          Container(
                                            margin: const EdgeInsets.symmetric(
                                                horizontal: 4),
                                            height: 140 * b.value / max,
                                            color: AppColors.pink,
                                          ),
                                          FittedBox(child: Text(b.key)),
                                        ],
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                  ),
                  const SizedBox(height: 12),
                  Text('Rekap Transaksi',
                      style: Theme.of(context).textTheme.titleMedium),
                  for (final s in sales)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(s.label),
                      subtitle:
                          Text(DateFormat('dd/MM/yyyy HH:mm').format(s.date)),
                      trailing: Text(rupiah(s.amount)),
                    ),
                ],
              );
            },
          ),
    );
  }
}
