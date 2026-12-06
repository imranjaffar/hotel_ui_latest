import 'package:flutter/material.dart';
import 'models/hotel_models.dart';
import 'screens/billing_screen.dart';
import 'screens/checkin_screen.dart';
import 'screens/rates_settings_screen.dart';
import 'screens/reports_diff_screen.dart';
import 'screens/rooms_screen.dart';
import 'service/hotel_api_service.dart';

void main() {
  runApp(const AureliaIndiaApp());
}

class AureliaIndiaApp extends StatelessWidget {
  const AureliaIndiaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Aurelia India PMS',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF0F766E),
        scaffoldBackgroundColor: const Color(0xFFF8FAFC),
      ),
      home: const HotelHomeShell(),
    );
  }
}

class HotelHomeShell extends StatefulWidget {
  const HotelHomeShell({super.key});

  @override
  State<HotelHomeShell> createState() => _HotelHomeShellState();
}

class _HotelHomeShellState extends State<HotelHomeShell> {
  final HotelApiService _api = HotelApiService();
  PropertySnapshot? _snapshot;
  ShiftDiffReport? _diffReport;
  bool _loading = true;
  String? _error;
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final results = await Future.wait([
        _api.fetchState(),
        _api.fetchShiftDiff(),
      ]);
      setState(() {
        _snapshot = results[0] as PropertySnapshot;
        _diffReport = results[1] as ShiftDiffReport;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _runMutation(
    Future<void> Function() action,
    String successMsg,
  ) async {
    try {
      await action();
      await _loadData();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(successMsg)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_snapshot?.propertyName ?? 'Aurelia India PMS'),
        actions: [
          IconButton(
            onPressed: _loadData,
            icon: const Icon(Icons.refresh),
            tooltip: 'Sync Property',
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_error!, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _loadData,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            )
          : IndexedStack(
              index: _tabIndex,
              children: [
                RoomsScreen(
                  rooms: _snapshot!.rooms,
                  gstConfig: _snapshot!.gstConfig,
                  catalog: _snapshot!.catalog,
                  onCreateRoom:
                      ({
                        required number,
                        required floor,
                        required wing,
                        required tier,
                        required nightlyRate,
                        int? gstRateOverride,
                        required maxGuests,
                        required sqm,
                        required status,
                        required housekeeping,
                        required assignedAttendant,
                        String? image,
                      }) => _runMutation(
                        () => _api.createRoom(
                          number: number,
                          floor: floor,
                          wing: wing,
                          tier: tier,
                          nightlyRate: nightlyRate,
                          gstRateOverride: gstRateOverride,
                          maxGuests: maxGuests,
                          sqm: sqm,
                          status: status,
                          housekeeping: housekeeping,
                          assignedAttendant: assignedAttendant,
                          image: image,
                        ),
                        'Room $number created',
                      ),
                  onDeleteRoom: (num) => _runMutation(
                    () => _api.deleteRoom(num),
                    'Room $num deleted',
                  ),
                  onToggleHousekeeping: (num, next) => _runMutation(
                    () => _api.updateRoom(num, housekeeping: next),
                    'Room $num updated to $next',
                  ),
                  onEditRoom:
                      (
                        num,
                        tier,
                        status,
                        hk,
                        rate,
                        gstOverride,
                        clearGst,
                        wing,
                        attendant, {
                        String? image,
                      }) => _runMutation(
                        () => _api.updateRoom(
                          num,
                          tier: tier,
                          status: status,
                          housekeeping: hk,
                          nightlyRate: rate,
                          gstRateOverride: gstOverride,
                          clearGstOverride: clearGst,
                          wing: wing,
                          assignedAttendant: attendant,
                          image: image,
                        ),
                        'Room $num updated',
                      ),
                  onUpdateCatalog: (patch) => _runMutation(
                    () => _api.updateCatalog(patch),
                    'Property catalog updated',
                  ),
                ),
                CheckInScreen(
                  reservations: _snapshot!.reservations,
                  catalog: _snapshot!.catalog,
                  onCreateReservation:
                      ({
                        required guestName,
                        required guestPhone,
                        required guestEmail,
                        required idType,
                        String? idLast4,
                        String? companyGstin,
                        required loyaltyTier,
                        required source,
                        required roomTier,
                        required nights,
                        double? nightlyRate,
                      }) => _runMutation(
                        () => _api.createReservation(
                          guestName: guestName,
                          guestPhone: guestPhone,
                          guestEmail: guestEmail,
                          idType: idType,
                          idLast4: idLast4,
                          companyGstin: companyGstin,
                          loyaltyTier: loyaltyTier,
                          source: source,
                          roomTier: roomTier,
                          nights: nights,
                          nightlyRate: nightlyRate,
                        ),
                        'Reservation created for $guestName',
                      ),
                  onAutoCheckIn: (id) => _runMutation(
                    () => _api.autoCheckIn(id),
                    'Guest checked in & NFC key issued',
                  ),
                ),
                BillingScreen(
                  reservations: _snapshot!.reservations,
                  folioItems: _snapshot!.folioItems,
                  catalog: _snapshot!.catalog,
                  api: _api,
                  onAddFolioItem:
                      (resId, category, description, qty, unitPrice, method) =>
                          _runMutation(
                            () => _api.addFolioItem(
                              resId,
                              category: category,
                              description: description,
                              quantity: qty,
                              unitPrice: unitPrice,
                              paymentMethod: method,
                            ),
                            'Folio item posted ($category)',
                          ),
                  onSettleFolio: (id, method) => _runMutation(
                    () => _api.settleWithMethod(id, method),
                    'Folio settled via $method',
                  ),
                ),
                RatesSettingsScreen(
                  snapshot: _snapshot!,
                  onSavePropertySettings: (name, gstin, address, cfg) =>
                      _runMutation(
                        () => _api.updatePropertySettings(
                          propertyName: name,
                          propertyGstin: gstin,
                          propertyAddress: address,
                          gstConfig: cfg,
                        ),
                        'Property GSTIN & Indian GST slabs saved',
                      ),
                  onBulkUpdateTier: (tier, rate, gstOverride, clearGst) =>
                      _runMutation(
                        () => _api.bulkUpdateTierRate(
                          tier,
                          rate,
                          gstRateOverride: gstOverride,
                          clearGstOverride: clearGst,
                        ),
                        'Updated tariff for $tier rooms',
                      ),
                  onUpdateCatalog: (patch) => _runMutation(
                    () => _api.updateCatalog(patch),
                    'Property catalog & options updated',
                  ),
                ),
                ReportsDiffScreen(
                  snapshot: _snapshot!,
                  diffReport: _diffReport,
                  api: _api,
                  onCaptureBaseline: (label) => _runMutation(
                    () => _api.captureAuditBaseline(label: label),
                    'Shift audit baseline captured',
                  ),
                ),
              ],
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.bed_outlined), label: 'Rooms'),
          NavigationDestination(
            icon: Icon(Icons.verified_user_outlined),
            label: 'Check-In',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            label: 'Billing',
          ),
          NavigationDestination(
            icon: Icon(Icons.currency_rupee),
            label: 'Rates',
          ),
          NavigationDestination(
            icon: Icon(Icons.analytics_outlined),
            label: 'Reports',
          ),
        ],
      ),
    );
  }
}
