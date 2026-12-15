import 'package:flutter/material.dart';

import '../services/competition_availability.dart';
import 'student_navigation.dart';

class CompetitionAvailabilityCard extends StatefulWidget {
  const CompetitionAvailabilityCard({
    super.key,
    required this.uid,
    required this.scale,
    this.store,
  });
  final String uid;
  final double scale;
  final CompetitionAvailabilityStore? store;
  @override
  State<CompetitionAvailabilityCard> createState() =>
      _CompetitionAvailabilityCardState();
}

class _CompetitionAvailabilityCardState
    extends State<CompetitionAvailabilityCard> {
  late CompetitionAvailabilityStore _store;
  bool _open = false,
      _loading = true,
      _saving = false,
      _loaded = false,
      _loadInFlight = false;
  int _generation = 0;
  String? _error;
  @override
  void initState() {
    super.initState();
    _store = widget.store ?? LocalCompetitionAvailabilityStore();
    _load();
  }

  @override
  void didUpdateWidget(covariant CompetitionAvailabilityCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.uid != widget.uid || oldWidget.store != widget.store) {
      _generation++;
      _store = widget.store ?? LocalCompetitionAvailabilityStore();
      _open = false;
      _loading = true;
      _saving = false;
      _loaded = false;
      _loadInFlight = false;
      _error = null;
      _load();
    }
  }

  Future<void> _load() async {
    if (_loadInFlight || _saving) return;
    final generation = _generation, uid = widget.uid, store = _store;
    _loadInFlight = true;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final open = await store.load(uid);
      if (mounted && generation == _generation) {
        setState(() {
          _open = open;
          _loaded = true;
        });
      }
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() => _error = 'Ketersediaan belum dapat dimuat. Coba lagi.');
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() {
          _loading = false;
          _loadInFlight = false;
        });
      }
    }
  }

  Future<void> _toggle() async {
    if (_loading || _saving || !_loaded) return;
    final generation = _generation,
        uid = widget.uid,
        store = _store,
        next = !_open;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await store.save(uid, next);
      if (mounted && generation == _generation) setState(() => _open = next);
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() => _error = 'Ketersediaan belum tersimpan. Coba lagi.');
      }
    } finally {
      if (mounted && generation == _generation) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.scale, enabled = _loaded && !_loading && !_saving;
    TextStyle text(
      double size,
      double line, {
      Color color = homeInk,
      FontWeight weight = FontWeight.w400,
    }) => TextStyle(
      fontFamily: 'Manrope',
      fontSize: size * s,
      height: line / size,
      color: color,
      fontWeight: weight,
    );
    final color = _loaded && _open ? homeRed : homeMuted;
    final status = _loading
        ? 'Memuat ketersediaan…'
        : !_loaded
        ? 'Ketersediaan belum dimuat'
        : _open
        ? 'Terbuka untuk lomba'
        : 'Tidak menerima undangan';
    return Container(
      key: const ValueKey('competition-availability-card'),
      padding: EdgeInsets.all(16 * s),
      decoration: BoxDecoration(
        color: homeSurface,
        border: Border.all(color: homeBorder),
        borderRadius: BorderRadius.circular(20 * s),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Ketersediaan', style: text(14, 20, weight: FontWeight.w600)),
          SizedBox(height: 8 * s),
          ConstrainedBox(
            constraints: BoxConstraints(minHeight: 48 * s),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Terbuka menerima\nundangan lomba',
                    style: text(14, 22),
                  ),
                ),
                SizedBox(width: 12 * s),
                Semantics(
                  label: 'Terbuka menerima undangan lomba',
                  toggled: _loaded ? _open : null,
                  enabled: enabled,
                  onTap: enabled ? _toggle : null,
                  child: ExcludeSemantics(
                    child: InkWell(
                      key: const ValueKey('availability-toggle'),
                      onTap: enabled ? _toggle : null,
                      borderRadius: BorderRadius.circular(13 * s),
                      child: SizedBox(
                        width: 44 * s,
                        height: 48 * s,
                        child: Center(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            width: 44 * s,
                            height: 26 * s,
                            padding: EdgeInsets.all(3 * s),
                            decoration: BoxDecoration(
                              color: _loaded && _open ? homeRed : homeMuted,
                              borderRadius: BorderRadius.circular(13 * s),
                            ),
                            alignment: _loaded && _open
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: Container(
                              width: 20 * s,
                              height: 20 * s,
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 10 * s),
          Semantics(
            liveRegion: true,
            child: Row(
              children: [
                Container(
                  width: 6 * s,
                  height: 6 * s,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
                SizedBox(width: 8 * s),
                Expanded(
                  child: Text(status, style: text(12, 20, color: color)),
                ),
              ],
            ),
          ),
          SizedBox(height: 8 * s),
          Text(
            !_loaded
                ? 'Statusmu belum dapat diperiksa. Coba muat ulang.'
                : _open
                ? 'Kamu tetap memutuskan menerima\natau menolak setiap undangan.'
                : 'Profilmu tidak muncul pada rekomendasi\nanggota baru selama status ini nonaktif.',
            style: text(12, 18, color: homeMuted),
          ),
          if (_saving)
            Padding(
              padding: EdgeInsets.only(top: 8 * s),
              child: Text(
                'Menyimpan ketersediaan…',
                style: text(12, 18, color: homeMuted),
              ),
            ),
          if (_error != null)
            Padding(
              padding: EdgeInsets.only(top: 8 * s),
              child: Semantics(
                liveRegion: true,
                child: Text(_error!, style: text(12, 18, color: homeRed)),
              ),
            ),
          if (!_loaded && !_loading)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: _load,
                child: const Text('Muat ulang ketersediaan'),
              ),
            ),
        ],
      ),
    );
  }
}
