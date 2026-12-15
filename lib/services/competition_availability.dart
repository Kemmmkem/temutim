import 'package:shared_preferences/shared_preferences.dart';

abstract class CompetitionAvailabilityStore {
  Future<bool> load(String uid);
  Future<void> save(String uid, bool open);
}

class LocalCompetitionAvailabilityStore
    implements CompetitionAvailabilityStore {
  LocalCompetitionAvailabilityStore({SharedPreferencesAsync? preferences})
    : _supplied = preferences;
  final SharedPreferencesAsync? _supplied;
  late final SharedPreferencesAsync _preferences =
      _supplied ?? SharedPreferencesAsync();
  String _key(String uid) {
    if (uid.isEmpty) throw ArgumentError.value(uid, 'uid');
    return 'competition-invitation-availability-v1-${Uri.encodeComponent(uid)}';
  }

  @override
  Future<bool> load(String uid) async =>
      await _preferences.getBool(_key(uid)) ?? false;
  @override
  Future<void> save(String uid, bool open) =>
      _preferences.setBool(_key(uid), open);
}
