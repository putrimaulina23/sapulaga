import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/ui.dart';
import '../data/event_repository.dart';
import 'event_card.dart';

class EventDetailPage extends ConsumerWidget {
  const EventDetailPage({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final events = ref.watch(eventsProvider);
    final event = events.value?.where((e) => e.id == id).firstOrNull;
    return Scaffold(
      appBar: AppBar(centerTitle: true, title: const Text('Detail Event')),
      body: event == null
          ? Center(
              child: events.isLoading
                  ? const CircularProgressIndicator()
                  : const MessageView('Event tidak tersedia.'),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Poster(event.poster, height: 200),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Tag(
                      event.open ? 'Pendaftaran Dibuka' : 'Ditutup',
                      event.open ? Colors.green.shade700 : Colors.deepOrange,
                    ),
                    const Spacer(),
                    Text(
                      event.feeText,
                      style: const TextStyle(
                        color: AppColors.pinkDark,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(event.name,
                    style: Theme.of(context).textTheme.headlineMedium),
                const Text('Diselenggarakan oleh SAPULAGA'),
                const SizedBox(height: 12),
                Panel(
                  child: Column(
                    children: [
                      IconLine(Icons.calendar_today_outlined, event.date),
                      IconLine(Icons.location_on_outlined, event.location),
                      IconLine(
                          Icons.groups_outlined,
                          'Kapasitas ${event.capacity} peserta/tim '
                          '(tersisa ${event.left})'),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text('Tentang Event',
                    style: Theme.of(context).textTheme.titleMedium),
                Text(event.description),
              ],
            ),
      bottomNavigationBar: event == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: PrimaryButton(
                  label: event.open
                      ? 'Daftar Event Sekarang'
                      : 'Pendaftaran Ditutup',
                  onPressed: () {
                    if (event.open) context.push('/home/event/$id/register');
                  },
                ),
              ),
            ),
    );
  }
}
