import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/ui.dart';
import '../data/event_repository.dart';
import 'event_card.dart';

class EventsView extends ConsumerStatefulWidget {
  const EventsView({super.key});

  @override
  ConsumerState<EventsView> createState() => _EventsViewState();
}

class _EventsViewState extends ConsumerState<EventsView> {
  String? _sport;

  @override
  Widget build(BuildContext context) {
    final events = ref.watch(eventsProvider);
    final all = events.value ?? [];
    final sports = {for (final e in all) e.sport};
    final list = all.where((e) => _sport == null || e.sport == _sport);

    return RefreshIndicator(
      onRefresh: () => ref.refresh(eventsProvider.future),
      child: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.navy,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Tag('KOMPETISI RESMI 2027', AppColors.pinkDark),
                SizedBox(height: 8),
                Text(
                  'Tunjukkan Aksimu di Arena!',
                  style: TextStyle(
                    color: AppColors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'Daftar turnamen futsal, badminton, hingga lari 5K '
                  'langsung dari aplikasi.',
                  style: TextStyle(color: AppColors.lavender, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
             OutlinedButton.icon(
            onPressed: () => context.push('/home/my-events'),
            icon: const Icon(Icons.history),
            label: const Text('Riwayat Pendaftaran Saya'),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                Pill(
                  label: 'Semua Event',
                  selected: _sport == null,
                  onTap: () => setState(() => _sport = null),
                ),
                for (final s in sports)
                  Pill(
                    label: s,
                    selected: _sport == s,
                    onTap: () => setState(() => _sport = s),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          if (events.isLoading && !events.hasValue)
            const Center(child: CircularProgressIndicator())
          else if (events.hasError && !events.hasValue)
            MessageView('Event gagal dimuat.',
                onRetry: () => ref.invalidate(eventsProvider))
          else if (list.isEmpty)
            const MessageView('Belum ada event.')
          else
            for (final e in list) EventCard(e),
        ],
      ),
    );
  }
}
