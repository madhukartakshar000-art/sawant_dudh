import 'package:shared_preferences/shared_preferences.dart';

class ChronosCacheRepository {
  static const String _activeSecretKey = 'CHRONOS_ACTIVE_SECRET';
  
  /// Call this IMMEDIATELY after Firestore document creation
  static Future<void> cacheActiveSecret(String secret) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_activeSecretKey, secret);
  }

  /// Customer App retrieves this for the QR generation if Firestore fails to load
  static Future<String?> getCachedSecret() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_activeSecretKey);
  }

  /// Call upon successful Owner validation / Order completion
  static Future<void> clearCache() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_activeSecretKey);
  }
}
