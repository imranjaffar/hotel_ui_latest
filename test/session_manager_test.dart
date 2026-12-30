import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_ui/utils/session_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('expired JWT session is cleared', () async {
    final expiredToken = _jwtWithExpiry(
      DateTime.now().subtract(const Duration(minutes: 1)),
    );

    await SessionManager.saveToken(expiredToken);

    expect(await SessionManager.isSessionValid(), isFalse);
    expect(await SessionManager.getToken(), isNull);
  });

  test('valid JWT session remains available', () async {
    final validToken = _jwtWithExpiry(
      DateTime.now().add(const Duration(minutes: 5)),
    );

    await SessionManager.saveToken(validToken);

    expect(await SessionManager.isSessionValid(), isTrue);
    expect(await SessionManager.getToken(), validToken);
  });
}

String _jwtWithExpiry(DateTime expiry) {
  final payload = base64Url.encode(
    utf8.encode(jsonEncode({'exp': expiry.millisecondsSinceEpoch ~/ 1000})),
  );
  return 'header.$payload.signature';
}
