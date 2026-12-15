import 'dart:async';

import 'package:temutim/services/competition_availability.dart';

class MemoryAvailabilityStore implements CompetitionAvailabilityStore {
  final values = <String, bool>{};
  int reads = 0, writes = 0;
  bool loadFailure = false, saveFailure = false;
  Completer<bool>? pendingLoad;
  Completer<void>? pendingSave;
  @override
  Future<bool> load(String uid) async {
    reads++;
    if (pendingLoad != null) return pendingLoad!.future;
    if (loadFailure) throw StateError('unavailable');
    return values[uid] ?? false;
  }

  @override
  Future<void> save(String uid, bool open) async {
    writes++;
    if (pendingSave != null) await pendingSave!.future;
    if (saveFailure) throw StateError('unavailable');
    values[uid] = open;
  }
}
