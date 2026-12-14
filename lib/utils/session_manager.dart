import 'package:shared_preferences/shared_preferences.dart';

class SessionManager {
  static const String tokenKey = "token";

  static const String usernameKey = "username";
  static const String roleKey = "role";
  static const String _onboardingKeyPrefix = "hotel_onboarding_completed:";

  // SAVE TOKEN
  static Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(tokenKey, token);
  }

  // GET TOKEN
  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.getString(tokenKey);
  }

  // SAVE USERNAME
  static Future<void> saveUsername(String username) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(usernameKey, username);
  }

  // GET USERNAME
  static Future<String?> getUsername() async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.getString(usernameKey);
  }

  static Future<void> saveRole(String role) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(roleKey, role);
  }

  static Future<String?> getRole() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(roleKey);
  }

  static Future<bool> hasCompletedHotelOnboarding() async {
    final username = await getUsername();
    if (username == null || username.isEmpty) return false;
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('$_onboardingKeyPrefix$username') ?? false;
  }

  static Future<void> completeHotelOnboarding() async {
    final username = await getUsername();
    if (username == null || username.isEmpty) {
      throw StateError('Cannot complete hotel onboarding without a username');
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('$_onboardingKeyPrefix$username', true);
  }

  // LOGOUT
  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(tokenKey);
    await prefs.remove(usernameKey);
    await prefs.remove(roleKey);
  }
}
