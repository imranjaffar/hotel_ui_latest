import 'dart:async';

import 'package:flutter/material.dart';
import 'package:hotel_ui/models/change_request.dart';
import 'package:hotel_ui/screens/checkout_screen.dart';
import 'models/hotel_models.dart';
import 'screens/billing_screen.dart';
import 'screens/checkin_screen.dart';
import 'screens/hotel_onboarding_screen.dart';
import 'screens/login_screen.dart';
import 'screens/rates_settings_screen.dart';
import 'screens/reports_diff_screen.dart';
import 'screens/rooms_screen.dart';
import 'service/hotel_api_service.dart';
import 'utils/session_manager.dart';
import 'screens/dashboard_screen.dart';
import 'screens/housekeeping_board_screen.dart';
import 'screens/in_house_guests_screen.dart';
import 'screens/room_rack_screen.dart';
import 'screens/hotel_module_screens.dart';

void main() {
  runApp(const AureliaIndiaApp());
}

class AureliaIndiaApp extends StatefulWidget {
  const AureliaIndiaApp({super.key});

  @override
  State<AureliaIndiaApp> createState() => _AureliaIndiaAppState();
}

class _AureliaIndiaAppState extends State<AureliaIndiaApp>
    with WidgetsBindingObserver {
  bool _checkingSession = true;
  bool _hasSession = false;
  bool _onboardingComplete = false;
  int _initialTabIndex = 0;
  Timer? _sessionTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _resetToLogin();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sessionTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _hasSession) {
      _checkSession();
    }
  }

  Future<void> _resetToLogin() async {
    await SessionManager.logout();
    if (!mounted) return;
    setState(() {
      _hasSession = false;
      _onboardingComplete = false;
      _checkingSession = false;
    });
  }

  Future<void> _onLoginSuccess() async {
    final onboardingComplete =
        await SessionManager.hasCompletedHotelOnboarding();
    if (!mounted) return;
    setState(() {
      _hasSession = true;
      _onboardingComplete = onboardingComplete;
    });
    await _scheduleSessionExpiry();
  }

  Future<void> _checkSession() async {
    if (!await SessionManager.isSessionValid()) {
      await _logout();
      return;
    }
    await _scheduleSessionExpiry();
  }

  Future<void> _scheduleSessionExpiry() async {
    _sessionTimer?.cancel();
    final expiry = await SessionManager.getSessionExpiry();
    if (expiry == null) {
      await _logout();
      return;
    }

    final remaining = expiry.difference(DateTime.now());
    if (remaining <= Duration.zero) {
      await _logout();
      return;
    }

    _sessionTimer = Timer(remaining, _logout);
  }

  Future<void> _completeOnboarding({required int initialTabIndex}) async {
    await SessionManager.completeHotelOnboarding();
    if (!mounted) return;
    setState(() {
      _onboardingComplete = true;
      _initialTabIndex = initialTabIndex;
    });
  }

  Future<void> _logout() async {
    _sessionTimer?.cancel();
    _sessionTimer = null;
    await SessionManager.logout();
    if (mounted) {
      setState(() {
        _hasSession = false;
        _onboardingComplete = false;
        _initialTabIndex = 0;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hotel Easy PMS',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF0F766E),
        scaffoldBackgroundColor: const Color(0xFFF8FAFC),
      ),
      home: _checkingSession
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : _hasSession
          ? _onboardingComplete
                ? HotelHomeShell(
                    initialTabIndex: _initialTabIndex,
                    onLogout: _logout,
                  )
                : HotelOnboardingScreen(onComplete: _completeOnboarding)
          : LoginScreen(onLoginSuccess: _onLoginSuccess),
    );
  }
}

class HotelHomeShell extends StatefulWidget {
  const HotelHomeShell({
    required this.onLogout,
    this.initialTabIndex = 0,
    super.key,
  });

  final Future<void> Function() onLogout;
  final int initialTabIndex;

  @override
  State<HotelHomeShell> createState() => _HotelHomeShellState();
}

class _HotelHomeShellState extends State<HotelHomeShell> {
  final HotelApiService _api = HotelApiService();
  PropertySnapshot? _snapshot;
  ShiftDiffReport? _diffReport;
  Set<String> _permissions = {'dashboard.view'};
  bool _loading = true;
  String? _error;
  late int _tabIndex = widget.initialTabIndex;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final results = await Future.wait<dynamic>([
        _api.fetchState(),
        _api.fetchMyPermissions(),
      ]);
      final permissions = results[1] as Set<String>;
      final diffReport = permissions.contains('reports.view')
          ? await _api.fetchShiftDiff()
          : null;
      final selectedTab = _canOpenTab(_tabIndex, permissions) ? _tabIndex : 0;
      if (!mounted) return;
      setState(() {
        _snapshot = results[0] as PropertySnapshot;
        _permissions = permissions;
        _diffReport = diffReport;
        _tabIndex = selectedTab;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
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

  Future<void> _checkoutGuest(CheckoutRequest request) async {
    final balance = _snapshot!.folioItems
        .where((item) => item.reservationId == request.reservationId)
        .fold<double>(0, (total, item) => total + item.amount);
    if (balance > 0.5) {
      await _api.settleWithMethod(request.reservationId, request.paymentMethod);
    }
    await _api.checkoutGuest(request);
  }

  bool _canOpenTab(int index, [Set<String>? currentPermissions]) {
    final permissions = currentPermissions ?? _permissions;
    final required = <int, String>{
      0: 'dashboard.view',
      1: 'rooms.view',
      2: 'reservations.manage',
      3: 'inHouse.manage',
      4: 'billing.view',
      5: 'checkout.manage',
      6: 'rates.manage',
      7: 'reports.view',
      8: 'rooms.view',
      9: 'housekeeping.manage',
      10: 'maintenance.view',
      11: 'crm.view',
      12: 'administration.manage',
      13: 'audit.view',
      14: 'nightAudit.run',
    };
    if (index == 6) {
      return permissions.contains('rates.manage') ||
          permissions.contains('settings.manage');
    }
    return permissions.contains(required[index]);
  }

  @override
  Widget build(BuildContext context) {
    final bottomTabItems = <(int, String, IconData)>[
      (0, 'Dashboard', Icons.dashboard_outlined),
      (3, 'In-House', Icons.hotel_outlined),
      (8, 'Room Rack', Icons.grid_view_outlined),
      (9, 'Housekeeping', Icons.cleaning_services_outlined),
      (5, 'Checkout', Icons.logout_outlined),
    ].where((item) => _canOpenTab(item.$1)).toList();
    final bottomTabIndices = bottomTabItems.map((item) => item.$1).toList();
    final selectedBottomTab = bottomTabIndices.indexOf(_tabIndex);
    final menuItems = <(int, String, IconData)>[
      (0, 'Dashboard', Icons.dashboard_outlined),
      (1, 'Rooms', Icons.hotel_outlined),
      (2, 'Check-In', Icons.person_add_alt_outlined),
      (3, 'In-House Guests', Icons.people_outline),
      (4, 'Billing', Icons.receipt_long_outlined),
      (5, 'Checkout', Icons.logout_outlined),
      (6, 'Rates', Icons.currency_rupee),
      (7, 'Reports', Icons.analytics_outlined),
      (8, 'Room Rack', Icons.grid_view_outlined),
      (9, 'Housekeeping', Icons.cleaning_services_outlined),
      (10, 'Maintenance', Icons.build_outlined),
      (11, 'Guest CRM', Icons.contact_page_outlined),
      (12, 'Administration', Icons.admin_panel_settings_outlined),
      (13, 'Audit Log', Icons.history),
      (14, 'Night Audit', Icons.nights_stay_outlined),
    ].where((item) => _canOpenTab(item.$1)).toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(_snapshot?.propertyName ?? 'Aurelia India PMS'),
        actions: [
          IconButton(
            onPressed: _loadData,
            icon: const Icon(Icons.refresh),
            tooltip: 'Sync Property',
          ),
          IconButton(
            onPressed: widget.onLogout,
            icon: const Icon(Icons.logout),
            tooltip: 'Sign out',
          ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
              ),
              child: Align(
                alignment: Alignment.bottomLeft,
                child: Text(
                  _snapshot?.propertyName ?? 'Hotel Operations',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ),
            for (final item in menuItems)
              ListTile(
                leading: Icon(item.$3),
                title: Text(item.$2),
                selected: _tabIndex == item.$1,
                onTap: () {
                  setState(() => _tabIndex = item.$1);
                  Navigator.of(context).pop();
                },
              ),
          ],
        ),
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
                DashboardScreen(
                  snapshot: _snapshot!,

                  onOpenRooms: () {
                    if (_canOpenTab(1)) setState(() => _tabIndex = 1);
                  },

                  onOpenCheckIn: () {
                    if (_canOpenTab(2)) setState(() => _tabIndex = 2);
                  },

                  onOpenInHouse: () {
                    if (_canOpenTab(3)) setState(() => _tabIndex = 3);
                  },

                  onOpenRoomRack: () {
                    if (_canOpenTab(8)) setState(() => _tabIndex = 8);
                  },

                  onOpenHousekeeping: () {
                    if (_canOpenTab(9)) setState(() => _tabIndex = 9);
                  },

                  onOpenBilling: () {
                    if (_canOpenTab(4)) setState(() => _tabIndex = 4);
                  },

                  onOpenRates: () {
                    if (_canOpenTab(6)) setState(() => _tabIndex = 6);
                  },

                  onOpenReports: () {
                    if (_canOpenTab(7)) setState(() => _tabIndex = 7);
                  },
                ),

                RoomsScreen(
                  rooms: _snapshot!.rooms,
                  gstConfig: _snapshot!.gstConfig,
                  catalog: _snapshot!.catalog,
                  canManageRooms: _permissions.contains('rooms.manage'),
                  canManageHousekeeping: _permissions.contains(
                    'housekeeping.manage',
                  ),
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
                    () => _permissions.contains('housekeeping.manage')
                        ? _api.updateHousekeepingRoom(num, housekeeping: next)
                        : _api.updateRoom(num, housekeeping: next),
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

                InHouseGuestsScreen(
                  reservations: _snapshot!.reservations,
                  rooms: _snapshot!.rooms,
                  folioItems: _snapshot!.folioItems,
                  catalog: _snapshot!.catalog,
                  onExtendStay: (reservationId, additionalNights) =>
                      _runMutation(
                        () => _api.extendStay(
                          reservationId,
                          additionalNights: additionalNights,
                        ),
                        'Stay extended by $additionalNights night(s)',
                      ),
                  onMoveRoom: (reservationId, roomNumber) => _runMutation(
                    () => _api.moveReservation(
                      reservationId,
                      roomNumber: roomNumber,
                    ),
                    'Guest moved to room $roomNumber',
                  ),
                  onAddCharge:
                      (
                        reservationId,
                        category,
                        description,
                        quantity,
                        amount,
                      ) => _runMutation(
                        () => _api.addFolioItem(
                          reservationId,
                          category: category,
                          description: description,
                          quantity: quantity,
                          unitPrice: amount,
                        ),
                        'Charge added to guest folio',
                      ),
                  onCheckout: (request) => _runMutation(
                    () => _checkoutGuest(request),
                    'Guest checked out successfully',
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
                CheckoutScreen(
                  reservations: _snapshot!.reservations,
                  folioItems: _snapshot!.folioItems,
                  catalog: _snapshot!.catalog,

                  onCheckout: (request) => _runMutation(
                    () => _checkoutGuest(request),
                    'Guest checked out successfully',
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

                RoomRackScreen(
                  rooms: _snapshot!.rooms,
                  reservations: _snapshot!.reservations,
                ),

                HousekeepingBoardScreen(
                  rooms: _snapshot!.rooms,
                  catalog: _snapshot!.catalog,
                  onUpdateStatus: (number, status) => _runMutation(
                    () => _api.updateHousekeepingRoom(
                      number,
                      housekeeping: status,
                    ),
                    'Room $number marked $status',
                  ),
                  onAssignTask: (number, attendant) => _runMutation(
                    () => _api.updateHousekeepingRoom(
                      number,
                      housekeeping: 'In Progress',
                      assignedAttendant: attendant,
                    ),
                    'Room $number assigned to $attendant',
                  ),
                ),
                _canOpenTab(10)
                    ? MaintenanceScreen(
                        api: _api,
                        rooms: _snapshot!.rooms,
                        permissions: _permissions,
                      )
                    : const SizedBox.shrink(),
                _canOpenTab(11)
                    ? GuestCrmScreen(
                        api: _api,
                        canManage: _permissions.contains('crm.manage'),
                      )
                    : const SizedBox.shrink(),
                _canOpenTab(12)
                    ? HotelAdministrationScreen(api: _api)
                    : const SizedBox.shrink(),
                _canOpenTab(13)
                    ? AuditLogScreen(api: _api)
                    : const SizedBox.shrink(),
                _canOpenTab(14)
                    ? NightAuditScreen(api: _api, snapshot: _snapshot!)
                    : const SizedBox.shrink(),
              ],
            ),
      bottomNavigationBar: bottomTabItems.length < 2
          ? null
          : NavigationBar(
              selectedIndex: selectedBottomTab < 0 ? 0 : selectedBottomTab,
              onDestinationSelected: (idx) =>
                  setState(() => _tabIndex = bottomTabIndices[idx]),
              labelBehavior:
                  NavigationDestinationLabelBehavior.onlyShowSelected,
              destinations: bottomTabItems
                  .map(
                    (item) => NavigationDestination(
                      icon: Icon(item.$3),
                      selectedIcon: Icon(item.$3),
                      label: item.$2,
                    ),
                  )
                  .toList(),
            ),
    );
  }
}
