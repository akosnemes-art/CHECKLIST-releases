import 'package:checklist_app/services/local_vault.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

abstract class TestPreferences {
  static void setMockInitialValues(Map<String, Object> values,
      {bool policyAccepted = true}) {
    SharedPreferencesStorePlatform.instance =
        InMemorySharedPreferencesStore.withData({
      if (policyAccepted)
        'flutter.checklist.privacy.v1': '1.1|2026-12-19T00:00:00Z',
      for (final entry in values.entries) 'flutter.${entry.key}': entry.value,
    });
  }

  static Future<VaultPreferences> getInstance() => VaultPreferences.open();
}
