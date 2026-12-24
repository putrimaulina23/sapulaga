import 'package:flutter/material.dart';

import '../data/payment_methods.dart';

class PaymentMethodPicker extends StatelessWidget {
  const PaymentMethodPicker({
    super.key,
    required this.value,
    required this.onChanged,
    this.includeCod = true,
  });

  final String value;
  final ValueChanged<String> onChanged;
  final bool includeCod;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Metode Pembayaran'),
        DropdownButton<String>(
          value: value,
          isExpanded: true,
          items: [
            for (final m in paymentMethods.entries
                .where((e) => includeCod || e.key != 'cod'))
              DropdownMenuItem(value: m.key, child: Text(m.value.$1)),
          ],
          onChanged: (v) => onChanged(v!),
        ),
      ],
    );
  }
}
