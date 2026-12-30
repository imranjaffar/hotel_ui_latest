import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:hotel_ui/models/change_request.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import '../models/hotel_models.dart';
import '../utils/session_manager.dart';

class HotelApiService {
  static const String _configuredBaseUrl = String.fromEnvironment(
    'HOTEL_API_BASE_URL',
  );

  static String get _defaultBaseUrl {
    if (kIsWeb) return 'http://localhost:8087/api';
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8087/api';
    }
    return 'http://localhost:8087/api';
  }

  final String baseUrl;
  final http.Client _client;

  HotelApiService({String? baseUrl, http.Client? client})
    : _client = client ?? http.Client(),
      baseUrl =
          (baseUrl ??
                  (_configuredBaseUrl.isEmpty
                      ? _defaultBaseUrl
                      : _configuredBaseUrl))
              .replaceFirst(RegExp(r'/+$'), '');

  String get _serverRootUrl {
    if (baseUrl.endsWith('/api')) {
      return baseUrl.substring(0, baseUrl.length - 4);
    }
    return baseUrl;
  }

  Future<Map<String, String>> _headers({bool json = false}) async {
    final token = await SessionManager.getToken();
    return {
      if (json) 'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  static final NumberFormat _inrFormat = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );

  static String formatInr(double amount) => _inrFormat.format(amount);

  Future<void> login({
    required String username,
    required String password,
  }) async {
    final response = await _client.post(
      Uri.parse('$_serverRootUrl/auth/login'),
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({'username': username, 'password': password}),
    );
    if (response.statusCode != 200) {
      throw Exception('Login failed (${response.statusCode})');
    }

    final body = jsonDecode(response.body);
    if (body is! Map<String, dynamic>) {
      throw const FormatException('Unexpected login response');
    }
    final token = body['token'];
    if (token is! String || token.isEmpty) {
      throw Exception(body['error']?.toString() ?? 'Login failed');
    }

    await SessionManager.saveToken(token);
    await SessionManager.saveUsername(body['username']?.toString() ?? username);
    await SessionManager.saveRole(body['role']?.toString() ?? '');
  }

  static int getGstSlabPercent(
    double nightlyRateInr, {
    GstConfig? config,
    int? overridePct,
  }) {
    if (overridePct != null) return overridePct;
    final lowMax = config?.lowSlabMaxInr ?? 1000;
    final midMax = config?.midSlabMaxInr ?? 7500;
    final midRate = config?.midSlabRatePct ?? 12;
    final highRate = config?.highSlabRatePct ?? 18;
    if (nightlyRateInr <= lowMax) return 0;
    if (nightlyRateInr <= midMax) return midRate;
    return highRate;
  }

  Future<PropertySnapshot> fetchState() async {
    final res = await _client.get(
      Uri.parse('$baseUrl/state'),
      headers: await _headers(),
    );
    if (res.statusCode != 200) {
      throw Exception('Failed to load hotel state (${res.statusCode})');
    }
    return PropertySnapshot.fromJson(jsonDecode(res.body));
  }

  Future<void> createRoom({
    required String number,
    required int floor,
    required String wing,
    required String tier,
    required double nightlyRate,
    int? gstRateOverride,
    required int maxGuests,
    required int sqm,
    required String status,
    required String housekeeping,
    required String assignedAttendant,
    String? image,
  }) async {
    final res = await _client.post(
      Uri.parse('$baseUrl/rooms'),
      headers: await _headers(json: true),
      body: jsonEncode({
        'number': number,
        'floor': floor,
        'wing': wing,
        'tier': tier,
        'nightlyRate': nightlyRate.round(),
        'gstRateOverride': gstRateOverride,
        'maxGuests': maxGuests,
        'sqm': sqm,
        'status': status,
        'housekeeping': housekeeping,
        'assignedAttendant': assignedAttendant,
        if (image != null && image.trim().isNotEmpty) 'image': image.trim(),
      }),
    );
    if (res.statusCode != 200 && res.statusCode != 201) {
      throw Exception('Failed to create room $number (${res.statusCode})');
    }
  }

  Future<void> deleteRoom(String roomNumber) async {
    final res = await _client.delete(
      Uri.parse('$baseUrl/rooms/$roomNumber'),
      headers: await _headers(),
    );
    if (res.statusCode != 200) {
      throw Exception('Unable to delete room $roomNumber (${res.statusCode})');
    }
  }

  Future<void> updateRoom(
    String roomNumber, {
    String? status,
    String? housekeeping,
    String? tier,
    int? floor,
    double? nightlyRate,
    int? gstRateOverride,
    bool clearGstOverride = false,
    String? wing,
    int? maxGuests,
    int? sqm,
    String? assignedAttendant,
    String? image,
  }) async {
    final payload = <String, dynamic>{};
    if (status != null) payload['status'] = status;
    if (housekeeping != null) payload['housekeeping'] = housekeeping;
    if (tier != null) payload['tier'] = tier;
    if (floor != null) payload['floor'] = floor;
    if (nightlyRate != null) payload['nightlyRate'] = nightlyRate.round();
    if (clearGstOverride) {
      payload['gstRateOverride'] = null;
    } else if (gstRateOverride != null) {
      payload['gstRateOverride'] = gstRateOverride;
    }
    if (wing != null) payload['wing'] = wing;
    if (maxGuests != null) payload['maxGuests'] = maxGuests;
    if (sqm != null) payload['sqm'] = sqm;
    if (assignedAttendant != null)
      payload['assignedAttendant'] = assignedAttendant;
    if (image != null) payload['image'] = image.trim();

    final res = await _client.patch(
      Uri.parse('$baseUrl/rooms/$roomNumber'),
      headers: await _headers(json: true),
      body: jsonEncode(payload),
    );
    if (res.statusCode != 200) {
      throw Exception('Unable to update room $roomNumber');
    }
  }

  Future<void> updateHousekeepingRoom(
    String roomNumber, {
    String? housekeeping,
    String? assignedAttendant,
  }) async {
    final res = await _client.patch(
      Uri.parse('$baseUrl/housekeeping/rooms/$roomNumber'),
      headers: await _headers(json: true),
      body: jsonEncode({
        if (housekeeping != null) 'housekeeping': housekeeping,
        if (assignedAttendant != null) 'assignedAttendant': assignedAttendant,
      }),
    );
    if (res.statusCode != 200) {
      throw Exception(
        'Unable to update housekeeping for room $roomNumber (${res.statusCode})',
      );
    }
  }

  Future<void> bulkUpdateTierRate(
    String tier,
    double nightlyRate, {
    int? gstRateOverride,
    bool clearGstOverride = false,
  }) async {
    final payload = <String, dynamic>{
      'tier': tier,
      'nightlyRate': nightlyRate.round(),
      'gstRateOverride': clearGstOverride ? null : gstRateOverride,
    };
    final res = await _client.post(
      Uri.parse('$baseUrl/rooms/bulk-rate'),
      headers: await _headers(json: true),
      body: jsonEncode(payload),
    );
    if (res.statusCode != 200) {
      throw Exception('Bulk tier tariff update failed (${res.statusCode})');
    }
  }

  Future<void> updatePropertySettings({
    required String propertyName,
    required String propertyGstin,
    required String propertyAddress,
    required GstConfig gstConfig,
  }) async {
    final res = await _client.patch(
      Uri.parse('$baseUrl/property/settings'),
      headers: await _headers(json: true),
      body: jsonEncode({
        'propertyName': propertyName,
        'propertyGstin': propertyGstin,
        'propertyAddress': propertyAddress,
        'gstConfig': {
          'lowSlabMax': gstConfig.lowSlabMaxInr,
          'midSlabMax': gstConfig.midSlabMaxInr,
          'midSlabRate': gstConfig.midSlabRatePct,
          'highSlabRate': gstConfig.highSlabRatePct,
        },
      }),
    );
    if (res.statusCode != 200) {
      throw Exception(
        'Failed to save property GST settings (${res.statusCode})',
      );
    }
  }

  Future<void> updateCatalog(Map<String, dynamic> patch) async {
    final res = await _client.patch(
      Uri.parse('$baseUrl/property/catalog'),
      headers: await _headers(json: true),
      body: jsonEncode(patch),
    );
    if (res.statusCode != 200) {
      throw Exception('Failed to update property catalog (${res.statusCode})');
    }
  }

  Future<void> createReservation({
    required String guestName,
    required String guestPhone,
    required String guestEmail,
    required String idType,
    String? idLast4,
    String? companyGstin,
    required String loyaltyTier,
    required String source,
    required String roomTier,
    required int nights,
    double? nightlyRate,
  }) async {
    final res = await _client.post(
      Uri.parse('$baseUrl/reservations'),
      headers: await _headers(json: true),
      body: jsonEncode({
        'guestName': guestName,
        'guestPhone': guestPhone,
        'guestEmail': guestEmail,
        'idType': idType,
        'idLast4': idLast4,
        'companyGstin': companyGstin,
        'loyaltyTier': loyaltyTier,
        'source': source,
        'roomTier': roomTier,
        'nights': nights,
        if (nightlyRate != null) 'nightlyRate': nightlyRate.round(),
      }),
    );
    if (res.statusCode != 200 && res.statusCode != 201) {
      throw Exception('Failed to create booking (${res.statusCode})');
    }
  }

  Future<void> autoCheckIn(String reservationId) async {
    final res = await _client.post(
      Uri.parse('$baseUrl/reservations/$reservationId/auto-checkin'),
      headers: await _headers(json: true),
    );
    if (res.statusCode != 200) {
      throw Exception('Check-in failed (${res.statusCode})');
    }
  }

  Future<void> extendStay(
    String reservationId, {
    required int additionalNights,
  }) async {
    if (additionalNights <= 0) {
      throw ArgumentError.value(additionalNights, 'additionalNights');
    }
    final res = await _client.post(
      Uri.parse('$baseUrl/reservations/$reservationId/extend-stay'),
      headers: await _headers(json: true),
      body: jsonEncode({'additionalNights': additionalNights}),
    );
    if (res.statusCode != 200) {
      throw Exception('Failed to extend stay (${res.statusCode})');
    }
  }

  Future<void> moveReservation(
    String reservationId, {
    required String roomNumber,
  }) async {
    final res = await _client.post(
      Uri.parse('$baseUrl/reservations/$reservationId/move-room'),
      headers: await _headers(json: true),
      body: jsonEncode({'roomNumber': roomNumber}),
    );
    if (res.statusCode != 200) {
      throw Exception('Failed to move reservation (${res.statusCode})');
    }
  }

  Future<void> addFolioItem(
    String reservationId, {
    required String category,
    required String description,
    required int quantity,
    required double unitPrice,
    String? paymentMethod,
  }) async {
    final res = await _client.post(
      Uri.parse('$baseUrl/folios/$reservationId/items'),
      headers: await _headers(json: true),
      body: jsonEncode({
        'category': category,
        'description': description,
        'quantity': quantity,
        'unitPrice': unitPrice,
        if (paymentMethod != null) 'paymentMethod': paymentMethod,
      }),
    );
    if (res.statusCode != 200 && res.statusCode != 201) {
      throw Exception('Failed to post folio line item (${res.statusCode})');
    }
  }

  Future<void> settleWithMethod(
    String reservationId,
    String paymentMethod,
  ) async {
    final res = await _client.post(
      Uri.parse('$baseUrl/folios/$reservationId/settle'),
      headers: await _headers(json: true),
      body: jsonEncode({'paymentMethod': paymentMethod}),
    );
    if (res.statusCode != 200) {
      throw Exception('Settlement failed (${res.statusCode})');
    }
  }

  Future<void> captureAuditBaseline({String? label}) async {
    final res = await _client.post(
      Uri.parse('$baseUrl/reports/baseline'),
      headers: await _headers(json: true),
      body: jsonEncode({'label': label}),
    );
    if (res.statusCode != 200) {
      throw Exception('Failed to capture shift baseline (${res.statusCode})');
    }
  }

  Future<ShiftDiffReport> fetchShiftDiff() async {
    final res = await _client.get(
      Uri.parse('$baseUrl/reports/diff'),
      headers: await _headers(),
    );
    if (res.statusCode != 200) {
      throw Exception('Failed to load shift diff report (${res.statusCode})');
    }
    return ShiftDiffReport.fromJson(jsonDecode(res.body));
  }

  Future<CustomerBill> fetchCustomerBill(String reservationId) async {
    final res = await _client.get(
      Uri.parse('$baseUrl/bills/$reservationId'),
      headers: await _headers(),
    );
    if (res.statusCode != 200) {
      throw Exception('Failed to generate customer bill (${res.statusCode})');
    }
    return CustomerBill.fromJson(jsonDecode(res.body));
  }

  Future<void> checkoutGuest(CheckoutRequest request) async {
    final res = await _client.post(
      Uri.parse('$baseUrl/reservations/${request.reservationId}/checkout'),
      headers: await _headers(json: true),
      body: jsonEncode(request.toJson()),
    );

    if (res.statusCode != 200) {
      throw Exception('Checkout failed (${res.statusCode})');
    }
  }

  Future<Set<String>> fetchMyPermissions() async {
    final res = await _client.get(
      Uri.parse('$baseUrl/permissions/mine'),
      headers: await _headers(),
    );
    if (res.statusCode != 200) {
      throw Exception('Failed to load permissions (${res.statusCode})');
    }
    return (jsonDecode(res.body) as List)
        .map((item) => item.toString())
        .toSet();
  }

  Future<List<MaintenanceTicket>> fetchMaintenanceTickets() async =>
      _decodeList(
        await _client.get(
          Uri.parse('$baseUrl/maintenance/tickets'),
          headers: await _headers(),
        ),
        MaintenanceTicket.fromJson,
        'maintenance tickets',
      );

  Future<List<MaintenanceAsset>> fetchMaintenanceAssets() async => _decodeList(
    await _client.get(
      Uri.parse('$baseUrl/maintenance/assets'),
      headers: await _headers(),
    ),
    MaintenanceAsset.fromJson,
    'maintenance assets',
  );

  Future<void> createMaintenanceTicket({
    required String title,
    required String description,
    required String priority,
    String? roomNumber,
    String? assetId,
    String? assignedTo,
  }) async {
    await _sendJson('POST', '$baseUrl/maintenance/tickets', {
      'title': title,
      'description': description,
      'priority': priority,
      if (roomNumber != null && roomNumber.isNotEmpty) 'roomNumber': roomNumber,
      if (assetId != null && assetId.isNotEmpty) 'assetId': assetId,
      if (assignedTo != null && assignedTo.isNotEmpty) 'assignedTo': assignedTo,
    }, 'create maintenance ticket');
  }

  Future<void> updateMaintenanceTicket(
    String id, {
    String? status,
    String? assignedTo,
    String? priority,
  }) async {
    await _sendJson('PATCH', '$baseUrl/maintenance/tickets/$id', {
      if (status != null) 'status': status,
      if (assignedTo != null) 'assignedTo': assignedTo,
      if (priority != null) 'priority': priority,
    }, 'update maintenance ticket');
  }

  Future<void> createMaintenanceAsset({
    required String name,
    required String category,
    String? roomNumber,
    String? notes,
  }) async {
    await _sendJson('POST', '$baseUrl/maintenance/assets', {
      'name': name,
      'category': category,
      if (roomNumber != null && roomNumber.isNotEmpty) 'roomNumber': roomNumber,
      if (notes != null && notes.isNotEmpty) 'notes': notes,
    }, 'create maintenance asset');
  }

  Future<void> updateMaintenanceAsset(
    String id, {
    required String name,
    required String category,
    required String status,
    required String notes,
  }) async {
    await _sendJson('PATCH', '$baseUrl/maintenance/assets/$id', {
      'name': name,
      'category': category,
      'status': status,
      'notes': notes,
    }, 'update maintenance asset');
  }

  Future<List<GuestCrmRecord>> fetchGuestCrmRecords() async => _decodeList(
    await _client.get(Uri.parse('$baseUrl/crm/guests'), headers: await _headers()),
    GuestCrmRecord.fromJson,
    'guest CRM profiles',
  );

  Future<void> updateGuestProfile(
    String id, {
    required List<String> preferences,
    required String notes,
  }) async {
    await _sendJson('PATCH', '$baseUrl/crm/guests/$id', {
      'preferences': preferences,
      'notes': notes,
    }, 'update guest profile');
  }

  Future<List<AuditLogEntry>> fetchAuditLog() async => _decodeList(
    await _client.get(Uri.parse('$baseUrl/audit/log'), headers: await _headers()),
    AuditLogEntry.fromJson,
    'audit log',
  );

  Future<List<NightAuditRecord>> fetchNightAudits() async => _decodeList(
    await _client.get(
      Uri.parse('$baseUrl/night-audit'),
      headers: await _headers(),
    ),
    NightAuditRecord.fromJson,
    'night audit history',
  );

  Future<void> runNightAudit({String? businessDate}) async {
    await _sendJson('POST', '$baseUrl/night-audit', {
      if (businessDate != null) 'businessDate': businessDate,
    }, 'run night audit');
  }

  Future<List<PermissionDefinition>> fetchPermissionDefinitions() async =>
      _decodeList(
        await _client.get(
          Uri.parse('$baseUrl/admin/permissions'),
          headers: await _headers(),
        ),
        PermissionDefinition.fromJson,
        'permission catalog',
      );

  Future<List<RoleDefinition>> fetchRoleDefinitions() async => _decodeList(
    await _client.get(
      Uri.parse('$baseUrl/admin/roles'),
      headers: await _headers(),
    ),
    RoleDefinition.fromJson,
    'roles',
  );

  Future<void> updateRolePermissions(
    String role,
    List<String> permissions,
  ) async {
    await _sendJson('PUT', '$baseUrl/admin/roles/$role', {
      'permissions': permissions,
    }, 'update role permissions');
  }

  Future<List<UserSummary>> fetchUsers() async => _decodeList(
    await _client.get(
      Uri.parse('$_serverRootUrl/users'),
      headers: await _headers(),
    ),
    UserSummary.fromJson,
    'users',
  );

  Future<void> createUser({
    required String username,
    required String password,
    required String role,
  }) async {
    await _sendJson('POST', '$_serverRootUrl/users/create', {
      'username': username,
      'password': password,
      'role': role,
    }, 'create user');
  }

  Future<void> updateUserStatus(int id, bool enabled) async {
    final uri = Uri.parse(
      '$_serverRootUrl/users/status',
    ).replace(queryParameters: {'id': '$id', 'enabled': '$enabled'});
    final res = await _client.post(uri, headers: await _headers());
    _ensureSuccess(res, 'update user status');
  }

  Future<void> updateUserRole(int id, String role) async {
    await _sendJson('PUT', '$_serverRootUrl/users/$id/role', {
      'role': role,
    }, 'update user role');
  }

  Future<List<T>> _decodeList<T>(
    http.Response response,
    T Function(Map<String, dynamic>) decode,
    String operation,
  ) {
    _ensureSuccess(response, 'load $operation');
    final body = jsonDecode(response.body);
    if (body is! List) throw FormatException('Unexpected $operation response');
    return Future.value(
      body.map((item) => decode(item as Map<String, dynamic>)).toList(),
    );
  }

  Future<void> _sendJson(
    String method,
    String url,
    Map<String, dynamic> body,
    String operation,
  ) async {
    final headers = await _headers(json: true);
    final encoded = jsonEncode(body);
    final response = switch (method) {
      'POST' => await _client.post(
        Uri.parse(url),
        headers: headers,
        body: encoded,
      ),
      'PATCH' => await _client.patch(
        Uri.parse(url),
        headers: headers,
        body: encoded,
      ),
      'PUT' => await _client.put(Uri.parse(url), headers: headers, body: encoded),
      _ => throw ArgumentError.value(method, 'method'),
    };
    _ensureSuccess(response, operation);
  }

  void _ensureSuccess(http.Response response, String operation) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Failed to $operation (${response.statusCode})');
    }
  }
}
