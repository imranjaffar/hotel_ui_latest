import 'package:flutter/material.dart';

import '../models/hotel_models.dart';
import '../widgets/paginated_list_view.dart';

class RoomRackScreen extends StatefulWidget {
  final List<HotelRoom> rooms;
  final List<GuestReservation> reservations;

  const RoomRackScreen({
    super.key,
    required this.rooms,
    required this.reservations,
  });

  @override
  State<RoomRackScreen> createState() => _RoomRackScreenState();
}

class _RoomRackScreenState extends State<RoomRackScreen> {
  String _filter = 'All';

  String _rackStatus(HotelRoom room) {
    final status = room.status.toLowerCase();
    if (status.contains('occupied')) return 'Occupied';
    if (status.contains('reserved')) return 'Reserved';
    if (status.contains('maintenance')) return 'Maintenance';
    if (room.housekeeping.toLowerCase().contains('dirty') ||
        status.contains('turnover')) {
      return 'Dirty';
    }
    return 'Available';
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Occupied':
        return const Color(0xFF2563EB);
      case 'Dirty':
        return const Color(0xFFEA580C);
      case 'Reserved':
        return const Color(0xFF7C3AED);
      case 'Maintenance':
        return const Color(0xFF64748B);
      default:
        return const Color(0xFF16A34A);
    }
  }

  GuestReservation? _guestFor(HotelRoom room) {
    for (final guest in widget.reservations) {
      if (guest.roomNumber == room.number &&
          guest.stage.trim().toLowerCase() == 'checked-in') {
        return guest;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final rooms =
        widget.rooms
            .where((room) => _filter == 'All' || _rackStatus(room) == _filter)
            .toList()
          ..sort((a, b) => a.number.compareTo(b.number));
    const statuses = [
      ('Available', Color(0xFF16A34A)),
      ('Occupied', Color(0xFF2563EB)),
      ('Dirty', Color(0xFFEA580C)),
      ('Reserved', Color(0xFF7C3AED)),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: Row(
            children: [
              for (final item in statuses)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: _RackLegend(color: item.$2, label: item.$1),
                ),
            ],
          ),
        ),
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: [
              for (final filter in [
                'All',
                'Available',
                'Occupied',
                'Dirty',
                'Reserved',
                'Maintenance',
              ])
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    label: Text(filter),
                    selected: _filter == filter,
                    onSelected: (_) => setState(() => _filter = filter),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: PaginatedGridView<HotelRoom>(
            items: rooms,
            searchHint: 'Search room number or tier',
            emptyMessage: 'No rooms in this status.',
            searchPredicate: (room, query) =>
                room.number.toLowerCase().contains(query) ||
                room.tier.toLowerCase().contains(query),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 170,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.15,
            ),
            itemBuilder: (context, room) {
              final status = _rackStatus(room);
              final color = _statusColor(status);
              final guest = _guestFor(room);
              return InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => showDialog<void>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: Text('Room ${room.number} · $status'),
                    content: Text(
                      '${room.tier}\n${room.wing} · Floor ${room.floor}\n'
                      'Housekeeping: ${room.housekeeping}\n'
                      '${guest == null ? "No current guest" : "Guest: ${guest.guestName}"}',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Close'),
                      ),
                    ],
                  ),
                ),
                child: Container(
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.08),
                    border: Border.all(color: color.withValues(alpha: 0.5)),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.meeting_room_outlined, color: color),
                          const Spacer(),
                          Container(
                            width: 9,
                            height: 9,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Text(
                        room.number,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        status,
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (guest != null)
                        Text(
                          guest.guestName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF64748B),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _RackLegend extends StatelessWidget {
  final Color color;
  final String label;

  const _RackLegend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 9,
        height: 9,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 5),
      Text(label, style: const TextStyle(fontSize: 12)),
    ],
  );
}
