import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

Color statusColor(String status) => switch (status) {
      'selesai' || 'diterima' || 'dikonfirmasi' => Colors.green.shade700,
      'dibatalkan' || 'ditolak' || 'pembayaran_ditolak' => Colors.red.shade700,
      'dikirim' => AppColors.navy,
      _ => Colors.deepOrange,
    };

AppBar adminBar(String title) => AppBar(
      centerTitle: true,
      backgroundColor: AppColors.navy,
      foregroundColor: AppColors.white,
      title: Text(title, style: const TextStyle(fontSize: 18)),
    );

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.icon, this.text, {super.key});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(children: [
        Icon(icon, size: 20, color: AppColors.pinkDark),
        const SizedBox(width: 8),
        Text(text,
            style: const TextStyle(
                fontWeight: FontWeight.w800, color: AppColors.navy)),
      ]),
    );
  }
}

class InfoRow extends StatelessWidget {
  const InfoRow(this.label, this.value, {super.key, this.strong = false});

  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 13)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: strong ? 17 : 13,
                fontWeight: FontWeight.w800,
                color: strong ? AppColors.pinkDark : AppColors.darkText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
