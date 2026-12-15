import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:temutim/services/notification_preferences.dart';

class MemoryPreferencesBackend extends Fake implements SharedPreferencesAsync {
  final data = <String, String>{};
  @override
  Future<String?> getString(String key) async => data[key];
  @override
  Future<void> setString(String key, String value) async {
    data[key] = value;
  }
}

void main() {
  test(
    'Local preferences survive reopening and are isolated between account IDs',
    () async {
      final backend = MemoryPreferencesBackend();
      final store = LocalNotificationPreferenceStore(preferences: backend);
      expect((await store.load('account-a')).invitations, isTrue);
      await store.save(
        'account-a',
        const NotificationPreferences(invitations: false, deadlines: true),
      );
      final reopened = LocalNotificationPreferenceStore(preferences: backend);
      expect((await reopened.load('account-a')).invitations, isFalse);
      expect((await reopened.load('account-a')).deadlines, isTrue);
      expect((await reopened.load('account-b')).invitations, isTrue);
      expect(backend.data.keys, hasLength(1));
    },
  );
  test('Malformed preferences are surfaced instead of silently overwriting saved choices', () async {
    final backend = MemoryPreferencesBackend();
    final store = LocalNotificationPreferenceStore(preferences: backend);
    await store.save('account-a', const NotificationPreferences());
    final key = backend.data.keys.single;
    for (final raw in [
      '{',
      '{"version":2,"invitations":true,"deadlines":true}',
      '{"version":1,"invitations":"false","deadlines":true}',
    ]) {
      backend.data[key] = raw;
      await expectLater(store.load('account-a'), throwsFormatException);
      expect(backend.data[key], raw);
    }
  });
}
