/// Only the host supplies persistent storage. The consent policy must also
/// work in isolated workers without access to the application's database.
abstract interface class AiConsentStore {
  static const settingKey = 'ai_data_sharing_consent_v1';

  Future<String?> getSetting(String key);
  Future<void> saveSetting(String key, String value);
}
