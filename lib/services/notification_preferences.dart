import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class NotificationPreferences {
  const NotificationPreferences({
    this.invitations = true,
    this.deadlines = true,
  });
  final bool invitations, deadlines;
}

abstract class NotificationPreferenceStore {
  Future<NotificationPreferences> load(String uid);
  Future<void> save(String uid, NotificationPreferences value);
}

class LocalNotificationPreferenceStore implements NotificationPreferenceStore {
  LocalNotificationPreferenceStore({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();
  final SharedPreferencesAsync _preferences;
  String _key(String uid) {
    if (uid.isEmpty) throw ArgumentError.value(uid, 'uid');
    return 'notification-preferences-v1-${Uri.encodeComponent(uid)}';
  }

  @override
  Future<NotificationPreferences> load(String uid) async {
    final raw = await _preferences.getString(_key(uid));
    if (raw == null) return const NotificationPreferences();
    final value = jsonDecode(raw);
    if (value is! Map ||
        value['version'] != 1 ||
        value['invitations'] is! bool ||
        value['deadlines'] is! bool) {
      throw const FormatException('Invalid notification preferences');
    }
    return NotificationPreferences(
      invitations: value['invitations'] as bool,
      deadlines: value['deadlines'] as bool,
    );
  }

  @override
  Future<void> save(String uid, NotificationPreferences value) =>
      _preferences.setString(
        _key(uid),
        jsonEncode({
          'version': 1,
          'invitations': value.invitations,
          'deadlines': value.deadlines,
        }),
      );
}
