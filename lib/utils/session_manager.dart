import 'package:shared_preferences/shared_preferences.dart';

class SessionManager {

  static const String tokenKey =
      "token";

  static const String usernameKey =
      "username";

  // SAVE TOKEN
  static Future<void> saveToken(
      String token,
      ) async {

    final prefs =
    await SharedPreferences.getInstance();

    await prefs.setString(
      tokenKey,
      token,
    );
  }

  // GET TOKEN
  static Future<String?> getToken()
  async {

    final prefs =
    await SharedPreferences.getInstance();

    return prefs.getString(tokenKey);
  }

  // SAVE USERNAME
  static Future<void> saveUsername(
      String username,
      ) async {

    final prefs =
    await SharedPreferences.getInstance();

    await prefs.setString(
      usernameKey,
      username,
    );
  }

  // GET USERNAME
  static Future<String?> getUsername()
  async {

    final prefs =
    await SharedPreferences.getInstance();

    return prefs.getString(usernameKey);
  }

  // LOGOUT
  static Future<void> logout() async {

    final prefs =
    await SharedPreferences.getInstance();

    await prefs.clear();
  }
}