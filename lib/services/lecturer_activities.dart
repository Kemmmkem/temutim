import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/lecturer_activity.dart';
import 'lecturer_activity_repository.dart';

class LecturerActivities extends ChangeNotifier {
  LecturerActivities({required this.uid, required this.repository});
  final String uid;
  final LecturerActivityRepository repository;
  List<LecturerActivity> _items = [];
  List<LecturerActivity> get items => List.unmodifiable(_items);
  bool loading = false, loaded = false, saving = false, _disposed = false;
  String? error;
  Future<void>? _loadFuture;
  StreamSubscription<List<LecturerActivity>>? _subscription;
  String newId() => repository.newId();
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> load({bool refresh = false}) {
    if (_disposed || saving || (loaded && !refresh)) return Future.value();
    return _loadFuture ??= _load();
  }

  Future<void> _load() async {
    loading = true;
    error = null;
    _notify();
    try {
      final source = repository;
      if (source is RealtimeLecturerActivityRepository &&
          _subscription == null) {
        final firstEvent = Completer<void>();
        _subscription = source
            .watch(uid)
            .listen(
              (result) {
                if (!_disposed) {
                  _items = result;
                  loaded = true;
                  error = null;
                  _notify();
                }
                if (!firstEvent.isCompleted) firstEvent.complete();
              },
              onError: (Object e) {
                if (!_disposed) {
                  error = e is ActivityProblem
                      ? e.message
                      : 'Kegiatan belum dapat dimuat. Coba lagi.';
                  _notify();
                }
                if (!firstEvent.isCompleted) firstEvent.complete();
              },
            );
        await firstEvent.future.timeout(const Duration(seconds: 15));
      } else {
        final result = await repository.load(uid);
        if (!_disposed) {
          _items = result;
          loaded = true;
        }
      }
    } catch (e) {
      if (!_disposed) {
        error = e is ActivityProblem
            ? e.message
            : 'Kegiatan belum dapat dimuat. Coba lagi.';
      }
    } finally {
      loading = false;
      _loadFuture = null;
      _notify();
    }
  }

  Future<LecturerActivity> save(LecturerActivity value) async {
    if (_disposed || saving) {
      throw const ActivityProblem('Tunggu proses sebelumnya selesai.');
    }
    if (!value.isValid) {
      throw const ActivityProblem('Lengkapi seluruh kebutuhan kegiatan.');
    }
    saving = true;
    _notify();
    try {
      await _loadFuture;
      if (_disposed) {
        throw const ActivityProblem('Sesi kegiatan sudah ditutup.');
      }
      final saved = await repository.save(uid, value);
      if (!_disposed) {
        _items = [saved, ..._items.where((a) => a.id != saved.id)];
        // A save ACK confirms this record, not a previously failed collection read.
        if (!loaded) error ??= 'Daftar kegiatan belum lengkap. Muat ulang untuk melihat seluruh kegiatanmu.';
      }
      return saved;
    } finally {
      saving = false;
      _notify();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}
