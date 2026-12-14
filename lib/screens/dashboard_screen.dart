import 'package:flutter/material.dart';

import '../models/hotel_models.dart';
import '../service/hotel_api_service.dart';

class DashboardScreen extends StatelessWidget {
  final PropertySnapshot snapshot;

  final VoidCallback onOpenRooms;
  final VoidCallback onOpenCheckIn;
  final VoidCallback onOpenBilling;
  final VoidCallback onOpenRates;
  final VoidCallback onOpenReports;
  final VoidCallback onOpenInHouse;
  final VoidCallback onOpenRoomRack;
  final VoidCallback onOpenHousekeeping;

  const DashboardScreen({
    super.key,
    required this.snapshot,
    required this.onOpenRooms,
    required this.onOpenCheckIn,
    required this.onOpenBilling,
    required this.onOpenRates,
    required this.onOpenReports,
    required this.onOpenInHouse,
    required this.onOpenRoomRack,
    required this.onOpenHousekeeping,
  });

  DateTime? _tryParseDate(String value) {
    try {
      return DateTime.parse(value);
    } catch (_) {
      return null;
    }
  }

  int get occupiedRooms =>
      snapshot.rooms.where((e) => e.status.toLowerCase() == 'occupied').length;

  int get availableRooms =>
      snapshot.rooms.where((e) => e.status.toLowerCase() == 'available').length;

  int get dirtyRooms => snapshot.rooms
      .where((e) => e.housekeeping.toLowerCase() == 'dirty')
      .length;

  int get arrivalsToday {
    final today = DateTime.now();

    return snapshot.reservations.where((r) {
      final dt = _tryParseDate(r.checkInDate);

      if (dt == null) return false;

      return dt.year == today.year &&
          dt.month == today.month &&
          dt.day == today.day;
    }).length;
  }

  int get departuresToday {
    final today = DateTime.now();

    return snapshot.reservations.where((r) {
      final dt = _tryParseDate(r.checkOutDate);

      if (dt == null) return false;

      return dt.year == today.year &&
          dt.month == today.month &&
          dt.day == today.day;
    }).length;
  }

  double get totalRevenue {
    return snapshot.folioItems
        .where((e) => e.amount > 0)
        .fold(0, (sum, e) => sum + e.amount);
  }

  double get openBalance {
    return snapshot.folioItems.fold(0.0, (sum, item) => sum + item.amount);
  }

  double get occupancyPct {
    if (snapshot.rooms.isEmpty) return 0;

    return (occupiedRooms / snapshot.rooms.length) * 100;
  }

  List<GuestReservation> get todayArrivals {
    final today = DateTime.now();

    return snapshot.reservations.where((r) {
      final dt = _tryParseDate(r.checkInDate);

      if (dt == null) return false;

      return dt.year == today.year &&
          dt.month == today.month &&
          dt.day == today.day;
    }).toList();
  }

  List<GuestReservation> get checkedInGuests {
    return snapshot.reservations
        .where((e) => e.stage.trim().toLowerCase() == 'checked-in')
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      children: [
        const Text(
          'Good Morning 👋',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
        ),

        const SizedBox(height: 4),

        Text(
          snapshot.propertyName,
          style: const TextStyle(fontSize: 14, color: Color(0xFF64748B)),
        ),

        const SizedBox(height: 20),

        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          mainAxisExtent: 120,
          children: [
            DashboardMetricCard(
              title: 'Occupancy',
              value: '${occupancyPct.toStringAsFixed(0)}%',
              icon: Icons.pie_chart,
              color: Colors.indigo,
            ),
            DashboardMetricCard(
              title: 'Occupied',
              value: occupiedRooms.toString(),
              icon: Icons.hotel,
              color: Colors.blue,
            ),
            DashboardMetricCard(
              title: 'Available',
              value: availableRooms.toString(),
              icon: Icons.check_circle,
              color: Colors.green,
            ),
            DashboardMetricCard(
              title: 'Dirty',
              value: dirtyRooms.toString(),
              icon: Icons.cleaning_services,
              color: Colors.orange,
            ),
            DashboardMetricCard(
              title: 'Revenue',
              value: HotelApiService.formatInr(totalRevenue),
              icon: Icons.currency_rupee,
              color: Colors.purple,
            ),
          ],
        ),

        const SizedBox(height: 20),

        Row(
          children: [
            Expanded(
              child: DashboardMetricCard(
                title: 'Arrivals',
                value: arrivalsToday.toString(),
                icon: Icons.login,
                color: Colors.teal,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DashboardMetricCard(
                title: 'Departures',
                value: departuresToday.toString(),
                icon: Icons.logout,
                color: Colors.red,
              ),
            ),
          ],
        ),

        const SizedBox(height: 20),

        const SectionTitle(title: 'Quick Actions'),

        const SizedBox(height: 8),

        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 3,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          mainAxisExtent: 120,
          children: [
            QuickActionTile(
              title: 'Rooms',
              icon: Icons.hotel,
              onTap: onOpenRooms,
            ),
            QuickActionTile(
              title: 'Check-In',
              icon: Icons.person_add_alt_1,
              onTap: onOpenCheckIn,
            ),

            QuickActionTile(
              title: 'In-House',
              icon: Icons.people,
              onTap: onOpenInHouse,
            ),

            QuickActionTile(
              title: 'Billing',
              icon: Icons.receipt_long,
              onTap: onOpenBilling,
            ),
            QuickActionTile(
              title: 'Rates',
              icon: Icons.currency_rupee,
              onTap: onOpenRates,
            ),
            QuickActionTile(
              title: 'Reports',
              icon: Icons.analytics,
              onTap: onOpenReports,
            ),
            QuickActionTile(
              title: 'Rooms',
              icon: Icons.meeting_room,
              onTap: onOpenRooms,
            ),
            QuickActionTile(
              title: 'Room Rack',
              icon: Icons.grid_view,
              onTap: onOpenRoomRack,
            ),
            QuickActionTile(
              title: 'Housekeeping',
              icon: Icons.cleaning_services,
              onTap: onOpenHousekeeping,
            ),
          ],
        ),

        const SizedBox(height: 20),

        const SectionTitle(title: 'Today Arrivals'),

        const SizedBox(height: 8),

        if (todayArrivals.isEmpty)
          const Card(child: ListTile(title: Text('No arrivals today')))
        else
          ...todayArrivals.map(
            (guest) => Card(
              child: ListTile(
                leading: const CircleAvatar(child: Icon(Icons.person)),
                title: Text(guest.guestName),
                subtitle: Text(guest.roomTier),
              ),
            ),
          ),

        const SizedBox(height: 20),

        const SectionTitle(title: 'Checked-In Guests'),

        const SizedBox(height: 8),

        if (checkedInGuests.isEmpty)
          const Card(child: ListTile(title: Text('No active guests')))
        else
          ...checkedInGuests
              .take(5)
              .map(
                (guest) => Card(
                  child: ListTile(
                    title: Text(guest.guestName),
                    subtitle: Text('Room ${guest.roomNumber ?? "-"}'),
                    trailing: Text(guest.confirmationCode),
                  ),
                ),
              ),

        const SizedBox(height: 20),

        Card(
          color: const Color(0xFFFFFBEB),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Icon(Icons.account_balance_wallet, color: Colors.orange),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Outstanding Balance'),
                      Text(
                        HotelApiService.formatInr(openBalance),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class DashboardMetricCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const DashboardMetricCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          Text(
            value,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          Text(title, style: const TextStyle(color: Color(0xFF64748B))),
        ],
      ),
    );
  }
}

class QuickActionTile extends StatelessWidget {
  final String title;
  final IconData icon;
  final VoidCallback onTap;

  const QuickActionTile({
    super.key,
    required this.title,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 28),
            const SizedBox(height: 8),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String title;

  const SectionTitle({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    );
  }
}
