import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/format.dart';

class Event {
  Event(this.data, this.taken);

  final Map<String, dynamic> data;
  final int taken;

  String get id => data['id'] as String;
  String get name => data['name'] as String;
  String get sport => data['sport'] as String;
  String get description => data['description'] as String;
  String get location => data['location'] as String;
  String? get poster => data['poster_url'] as String?;
  num get fee => data['fee'] as num;
  int get capacity => data['capacity'] as int;
  int get left => capacity > taken ? capacity - taken : 0;
  DateTime get startsAt =>
      DateTime.parse(data['starts_at'] as String).toLocal();
  String get date => DateFormat('dd/MM/yyyy, HH:mm').format(startsAt);
  String get feeText => fee == 0 ? 'Gratis' : rupiah(fee);
  bool get open => left > 0 && startsAt.isAfter(DateTime.now());
}

final eventsProvider = FutureProvider.autoDispose<List<Event>>((ref) async {
  final client = Supabase.instance.client;
  final rows = await client
      .from('events')
      .select()
      .eq('is_active', true)
      .order('starts_at');
  final slots = await client.rpc<List<dynamic>>('event_slots');
  final taken = {
    for (final s in slots) s['event_id'] as String: s['taken'] as int,
  };
  return [for (final r in rows) Event(r, taken[r['id']] ?? 0)];
});

final myRegistrationsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  final client = Supabase.instance.client;
  return client
      .from('event_registrations')
      .select('*, events(*), payments(*)')
      .eq('user_id', client.auth.currentUser!.id)
      .order('created_at', ascending: false);
});
