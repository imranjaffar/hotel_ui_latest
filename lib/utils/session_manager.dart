import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class SessionManager {
  static const String tokenKey = "token";

  static const String usernameKey = "username";
  static const String roleKey = "role";
  static const String sessionExpiryKey = "session_expiry";
  static const String _onboardingKeyPrefix = "hotel_onboarding_completed:";
  static const Duration _defaultSessionDuration = Duration(minutes: 30);

  // SAVE TOKEN
  static Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(tokenKey, token);
    final expiry =
        _getJwtExpiry(token) ?? DateTime.now().add(_defaultSessionDuration);
    await prefs.setInt(sessionExpiryKey, expiry.millisecondsSinceEpoch);
  }

  // GET TOKEN
  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();

    if (!await isSessionValid()) return null;
    return prefs.getString(tokenKey);
  }

  static Future<DateTime?> getSessionExpiry() async {
    final prefs = await SharedPreferences.getInstance();
    final expiryMillis = prefs.getInt(sessionExpiryKey);
    if (expiryMillis == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(expiryMillis);
  }

  static Future<bool> isSessionValid() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(tokenKey);
    final expiryMillis = prefs.getInt(sessionExpiryKey);
    if (token == null ||
        token.isEmpty ||
        expiryMillis == null ||
        expiryMillis <= DateTime.now().millisecondsSinceEpoch) {
      await logout();
      return false;
    }
    return true;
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
    await prefs.remove(sessionExpiryKey);
    await prefs.remove(usernameKey);
    await prefs.remove(roleKey);
  }

  static DateTime? _getJwtExpiry(String token) {
    final parts = token.split('.');
    if (parts.length != 3) return null;

    try {
      final payload = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      );
      if (payload is! Map<String, dynamic>) return null;
      final exp = payload['exp'];
      if (exp is int) {
        return DateTime.fromMillisecondsSinceEpoch(exp * 1000);
      }
      if (exp is double) {
        return DateTime.fromMillisecondsSinceEpoch((exp * 1000).round());
      }
    } on FormatException {
      return null;
    } on ArgumentError {
      return null;
    }
    return null;
  }
}
