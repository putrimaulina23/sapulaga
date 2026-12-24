import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/product_image.dart';
import '../../../core/widgets/ui.dart';
import '../data/event_repository.dart';

class Poster extends StatelessWidget {
  const Poster(this.path, {super.key, this.height = 150});

  final String? path;
  final double height;

  @override
  Widget build(BuildContext context) {
    final source = path;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: source == null
            ? const ProductImage(null)
            : source.startsWith('http')
                ? Image.network(source, fit: BoxFit.cover)
                : Image.asset(source, fit: BoxFit.cover),
      ),
    );
  }
}

class IconLine extends StatelessWidget {
  const IconLine(this.icon, this.text, {super.key});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Icon(icon, size: 15, color: AppColors.pinkDark),
          const SizedBox(width: 6),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 12))),
        ],
      ),
    );
  }
}

class EventCard extends StatelessWidget {
  const EventCard(this.event, {super.key});

  final Event event;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Panel(
        padding: 8,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Poster(event.poster),
            const SizedBox(height: 8),
            Row(
              children: [
                Tag(
                  event.open ? 'Tersedia ${event.left} Slot' : 'Ditutup',
                  event.left > 8 ? Colors.green.shade700 : Colors.deepOrange,
                ),
                const Spacer(),
                Text(
                  event.feeText,
                  style: const TextStyle(
                      color: AppColors.pinkDark, fontWeight: FontWeight.w800),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(event.name,
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w800)),
            IconLine(Icons.calendar_today_outlined, event.date),
            IconLine(Icons.location_on_outlined, event.location),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => context.push('/home/event/${event.id}'),
                style: FilledButton.styleFrom(
                    backgroundColor: AppColors.pinkDark),
                child: const Text('Lihat Event'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
