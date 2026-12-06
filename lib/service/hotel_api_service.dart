import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import '../models/hotel_models.dart';

class HotelApiService {
  // Points to Android Emulator localhost -> Java Spring Boot (8080)
  final String baseUrl;

  HotelApiService({this.baseUrl = 'http://10.0.2.2:8080/api'});

  static final NumberFormat _inrFormat = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );

  static String formatInr(double amount) => _inrFormat.format(amount);

  static int getGstSlabPercent(double nightlyRateInr, {GstConfig? config, int? overridePct}) {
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
    final res = await http.get(Uri.parse('$baseUrl/state'));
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
    final res = await http.post(
      Uri.parse('$baseUrl/rooms'),
      headers: {'Content-Type': 'application/json'},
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
    final res = await http.delete(Uri.parse('$baseUrl/rooms/$roomNumber'));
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
    if (assignedAttendant != null) payload['assignedAttendant'] = assignedAttendant;
    if (image != null) payload['image'] = image.trim();

    final res = await http.patch(
      Uri.parse('$baseUrl/rooms/$roomNumber'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );
    if (res.statusCode != 200) {
      throw Exception('Unable to update room $roomNumber');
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
    final res = await http.post(
      Uri.parse('$baseUrl/rooms/bulk-rate'),
      headers: {'Content-Type': 'application/json'},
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
    final res = await http.patch(
      Uri.parse('$baseUrl/property/settings'),
      headers: {'Content-Type': 'application/json'},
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
      throw Exception('Failed to save property GST settings (${res.statusCode})');
    }
  }

  Future<void> updateCatalog(Map<String, dynamic> patch) async {
    final res = await http.patch(
      Uri.parse('$baseUrl/property/catalog'),
      headers: {'Content-Type': 'application/json'},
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
    final res = await http.post(
      Uri.parse('$baseUrl/reservations'),
      headers: {'Content-Type': 'application/json'},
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
    final res = await http.post(
      Uri.parse('$baseUrl/reservations/$reservationId/auto-checkin'),
      headers: {'Content-Type': 'application/json'},
    );
    if (res.statusCode != 200) {
      throw Exception('Check-in failed (${res.statusCode})');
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
    final res = await http.post(
      Uri.parse('$baseUrl/folios/$reservationId/items'),
      headers: {'Content-Type': 'application/json'},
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

  Future<void> settleWithMethod(String reservationId, String paymentMethod) async {
    final res = await http.post(
      Uri.parse('$baseUrl/folios/$reservationId/settle'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'paymentMethod': paymentMethod}),
    );
    if (res.statusCode != 200) {
      throw Exception('Settlement failed (${res.statusCode})');
    }
  }

  Future<void> captureAuditBaseline({String? label}) async {
    final res = await http.post(
      Uri.parse('$baseUrl/reports/baseline'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'label': label}),
    );
    if (res.statusCode != 200) {
      throw Exception('Failed to capture shift baseline (${res.statusCode})');
    }
  }

  Future<ShiftDiffReport> fetchShiftDiff() async {
    final res = await http.get(Uri.parse('$baseUrl/reports/diff'));
    if (res.statusCode != 200) {
      throw Exception('Failed to load shift diff report (${res.statusCode})');
    }
    return ShiftDiffReport.fromJson(jsonDecode(res.body));
  }

  Future<CustomerBill> fetchCustomerBill(String reservationId) async {
    final res = await http.get(Uri.parse('$baseUrl/bills/$reservationId'));
    if (res.statusCode != 200) {
      throw Exception('Failed to generate customer bill (${res.statusCode})');
    }
    return CustomerBill.fromJson(jsonDecode(res.body));
  }
}
