import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/utils/proof_upload.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../events/presentation/event_card.dart';
import '../../shared/admin_data.dart';

class EventFormPage extends StatefulWidget {
  const EventFormPage({super.key, this.event});

  final Map<String, dynamic>? event;

  @override
  State<EventFormPage> createState() => _EventFormPageState();
}

class _EventFormPageState extends State<EventFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final _old = widget.event;
  late final _name = TextEditingController(text: _old?['name'] as String?);
  late final _sport = TextEditingController(text: _old?['sport'] as String?);
  late final _location =
      TextEditingController(text: _old?['location'] as String?);
  late final _description =
      TextEditingController(text: _old?['description'] as String?);
  late final _fee = TextEditingController(
      text: (_old?['fee'] as num?)?.round().toString());
  late final _capacity =
      TextEditingController(text: _old?['capacity']?.toString());
  late String? _poster = _old?['poster_url'] as String?;
  late bool _active = _old?['is_active'] as bool? ?? true;
  late DateTime? _date = _old == null
      ? null
      : DateTime.parse(_old['starts_at'] as String).toLocal();
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [
      _name,
      _sport,
      _location,
      _description,
      _fee,
      _capacity,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final start = _date ?? now.add(const Duration(days: 7));
    final day = await showDatePicker(
      context: context,
      initialDate: start,
      firstDate: start.isBefore(now) ? start : now,
      lastDate: DateTime(2035),
    );
    if (day == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(start),
    );
    if (time == null || !mounted) return;
    setState(() => _date =
        DateTime(day.year, day.month, day.day, time.hour, time.minute));
  }

  Future<void> _upload() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      final path = await pickAndUpload('event-posters', 'poster');
      if (path != null) {
        _poster = db.storage.from('event-posters').getPublicUrl(path);
      }
    } catch (e) {
      showMessage(messenger, saveError(e));
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _save() async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    if (!_formKey.currentState!.validate()) return;
    if (_date == null) {
      showMessage(messenger, 'Pilih tanggal event dulu');
      return;
    }
    setState(() => _busy = true);
    final data = {
      'name': _name.text.trim(),
      'sport': _sport.text.trim(),
      'location': _location.text.trim(),
      'description': _description.text.trim(),
      'fee': int.parse(_fee.text.trim()),
      'capacity': int.parse(_capacity.text.trim()),
      'poster_url': _poster,
      'is_active': _active,
      'starts_at': _date!.toUtc().toIso8601String(),
    };
    try {
      if (_old == null) {
        await db.from('events').insert(data);
      } else {
        await db.from('events').update(data).eq('id', _old['id'] as String);
      }
      showMessage(messenger, 'Event tersimpan');
      navigator.pop();
    } catch (e) {
      showMessage(messenger, saveError(e));
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _field(String label, TextEditingController controller,
      {int? min}) {
    return AppTextField(
      label: label,
      hint: label,
      controller: controller,
      keyboardType: min == null ? null : TextInputType.number,
      validator: (v) {
        final value = v?.trim() ?? '';
        if (value.isEmpty) return '$label wajib diisi';
        if (min != null && (int.tryParse(value) ?? -1) < min) {
          return 'Isi angka minimal $min';
        }
        return null;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar:
          AppBar(title: Text(_old == null ? 'Tambah Event' : 'Edit Event')),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Poster(_poster),
              OutlinedButton.icon(
                onPressed: _busy ? null : _upload,
                icon: const Icon(Icons.upload),
                label: const Text('Unggah Poster'),
              ),
              const SizedBox(height: 12),
              _field('Nama Event', _name),
              _field('Cabang Olahraga', _sport),
              _field('Lokasi', _location),
              _field('Deskripsi', _description),
              _field('Biaya (0 jika gratis)', _fee, min: 0),
              _field('Kuota Peserta', _capacity, min: 1),
              OutlinedButton.icon(
                onPressed: _pickDate,
                icon: const Icon(Icons.calendar_today_outlined),
                label: Text(_date == null
                    ? 'Pilih Tanggal dan Jam'
                    : DateFormat('dd/MM/yyyy HH:mm').format(_date!)),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Tampilkan ke pengguna'),
                value: _active,
                onChanged: (v) => setState(() => _active = v),
              ),
              PrimaryButton(label: 'Simpan', busy: _busy, onPressed: _save),
            ],
          ),
        ),
      ),
    );
  }
}
