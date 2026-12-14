import 'package:flutter/material.dart';
import 'package:hotel_ui/models/change_request.dart';

import '../models/hotel_models.dart';
import '../service/hotel_api_service.dart';

class InHouseGuestsScreen extends StatefulWidget {
  final List<GuestReservation> reservations;
  final List<HotelRoom> rooms;
  final List<FolioLineItem> folioItems;
  final PropertyCatalog catalog;
  final Future<void> Function(String reservationId, int additionalNights)
  onExtendStay;
  final Future<void> Function(String reservationId, String roomNumber)
  onMoveRoom;
  final Future<void> Function(
    String reservationId,
    String category,
    String description,
    int quantity,
    double unitPrice,
  )
  onAddCharge;
  final Future<void> Function(CheckoutRequest request) onCheckout;

  const InHouseGuestsScreen({
    super.key,
    required this.reservations,
    required this.rooms,
    required this.folioItems,
    required this.catalog,
    required this.onExtendStay,
    required this.onMoveRoom,
    required this.onAddCharge,
    required this.onCheckout,
  });

  @override
  State<InHouseGuestsScreen> createState() => _InHouseGuestsScreenState();
}

class _InHouseGuestsScreenState extends State<InHouseGuestsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  int _page = 0;

  List<GuestReservation> get _guests => widget.reservations.where((guest) {
    final isCheckedIn = guest.stage.trim().toLowerCase() == 'checked-in';
    final query = _query.trim().toLowerCase();
    return isCheckedIn &&
        (query.isEmpty ||
            guest.guestName.toLowerCase().contains(query) ||
            guest.roomNumber?.toLowerCase().contains(query) == true ||
            guest.confirmationCode.toLowerCase().contains(query));
  }).toList();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  double _balanceFor(GuestReservation guest) => widget.folioItems
      .where((item) => item.reservationId == guest.id)
      .fold(0, (balance, item) => balance + item.amount);

  Future<void> _extendStay(GuestReservation guest) async {
    final controller = TextEditingController(text: '1');
    final nights = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Extend stay'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Additional nights',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final value = int.tryParse(controller.text.trim());
              if (value != null && value > 0) Navigator.pop(context, value);
            },
            child: const Text('Extend'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (nights != null) await widget.onExtendStay(guest.id, nights);
  }

  Future<void> _moveRoom(GuestReservation guest) async {
    final availableRooms = widget.rooms
        .where(
          (room) =>
              room.status.toLowerCase() == 'available' &&
              (room.housekeeping.toLowerCase() == 'clean' ||
                  room.housekeeping.toLowerCase() == 'inspected') &&
              room.number != guest.roomNumber,
        )
        .toList();
    if (availableRooms.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No available rooms to move this guest.')),
      );
      return;
    }

    final roomNumber = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Move to room'),
        children: availableRooms
            .map(
              (room) => SimpleDialogOption(
                onPressed: () => Navigator.pop(context, room.number),
                child: Text('Room ${room.number} · ${room.tier}'),
              ),
            )
            .toList(),
      ),
    );
    if (roomNumber != null) await widget.onMoveRoom(guest.id, roomNumber);
  }

  Future<void> _addCharge(GuestReservation guest) async {
    final chargeCategories = widget.catalog.folioCategories
        .where((category) => category.type != 'credit')
        .toList();
    if (chargeCategories.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No charge categories are configured.')),
      );
      return;
    }

    var category = chargeCategories.first.name;
    final descriptionController = TextEditingController();
    final amountController = TextEditingController();
    final charge = await showDialog<(String, String, double)>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add charge'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: category,
                decoration: const InputDecoration(labelText: 'Category'),
                items: chargeCategories
                    .map(
                      (item) => DropdownMenuItem(
                        value: item.name,
                        child: Text(item.name),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setDialogState(() => category = value);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descriptionController,
                decoration: const InputDecoration(labelText: 'Description'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: amountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Amount',
                  prefixText: '₹ ',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final amount = double.tryParse(amountController.text.trim());
                if (amount != null && amount > 0) {
                  Navigator.pop(context, (
                    category,
                    descriptionController.text.trim(),
                    amount,
                  ));
                }
              },
              child: const Text('Post charge'),
            ),
          ],
        ),
      ),
    );
    descriptionController.dispose();
    amountController.dispose();
    if (charge != null) {
      await widget.onAddCharge(
        guest.id,
        charge.$1,
        charge.$2.isEmpty ? charge.$1 : charge.$2,
        1,
        charge.$3,
      );
    }
  }

  Future<void> _checkout(GuestReservation guest) async {
    final balance = _balanceFor(guest);
    var method = widget.catalog.paymentMethods.isNotEmpty
        ? widget.catalog.paymentMethods.first
        : 'UPI';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Checkout guest?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${guest.guestName} · Room ${guest.roomNumber ?? "-"}'),
              Text(
                'Outstanding: ${HotelApiService.formatInr(balance > 0 ? balance : 0)}',
              ),
              const SizedBox(height: 12),
              if (widget.catalog.paymentMethods.isNotEmpty)
                DropdownButtonFormField<String>(
                  initialValue: method,
                  decoration: const InputDecoration(
                    labelText: 'Settlement method',
                  ),
                  items: widget.catalog.paymentMethods
                      .map(
                        (item) =>
                            DropdownMenuItem(value: item, child: Text(item)),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setDialogState(() => method = value);
                  },
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Checkout'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true) return;
    await widget.onCheckout(
      CheckoutRequest(
        reservationId: guest.id,
        paymentMethod: method,
        disableDigitalKey: true,
        releaseRoom: true,
        markRoomDirty: true,
        createHousekeepingTask: true,
      ),
    );
  }

  void _viewRoom(GuestReservation guest) {
    final room = widget.rooms
        .where((item) => item.number == guest.roomNumber)
        .firstOrNull;
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Room ${guest.roomNumber ?? "-"}'),
        content: Text(
          room == null
              ? 'Room details are not available.'
              : '${room.tier}\n${room.wing} · Floor ${room.floor}\n'
                    'Status: ${room.status}\nHousekeeping: ${room.housekeeping}\n'
                    'Attendant: ${room.assignedAttendant}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final guests = _guests;
    final pageCount = guests.isEmpty ? 1 : (guests.length / 20).ceil();
    if (_page >= pageCount) _page = pageCount - 1;
    final pageGuests = guests.skip(_page * 20).take(20).toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _searchController,
            onChanged: (value) => setState(() {
              _query = value;
              _page = 0;
            }),
            decoration: InputDecoration(
              hintText: 'Search guest, room, or confirmation',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _searchController.clear();
                        setState(() {
                          _query = '';
                          _page = 0;
                        });
                      },
                      icon: const Icon(Icons.clear),
                    ),
              border: const OutlineInputBorder(),
            ),
          ),
        ),
        Expanded(
          child: Column(
            children: [
              Expanded(
                child: pageGuests.isEmpty
                    ? Center(
                        child: Text(
                          _query.isEmpty
                              ? 'No in-house guests.'
                              : 'No guests match “$_query”.',
                          style: const TextStyle(color: Color(0xFF64748B)),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                        itemCount: pageGuests.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final guest = pageGuests[index];
                          return Card(
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: const BorderSide(color: Color(0xFFE2E8F0)),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const CircleAvatar(
                                        child: Icon(Icons.person_outline),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              guest.guestName,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 16,
                                              ),
                                            ),
                                            Text(
                                              'Room ${guest.roomNumber ?? "-"} · ${guest.confirmationCode}',
                                              style: const TextStyle(
                                                color: Color(0xFF64748B),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Text(
                                        HotelApiService.formatInr(
                                          _balanceFor(guest),
                                        ),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    '${guest.checkInDate} → ${guest.checkOutDate} · ${guest.nights} nights',
                                    style: const TextStyle(
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 4,
                                    children: [
                                      _GuestAction(
                                        label: 'View Room',
                                        icon: Icons.meeting_room_outlined,
                                        onPressed: () => _viewRoom(guest),
                                      ),
                                      _GuestAction(
                                        label: 'Extend',
                                        icon: Icons.event_available_outlined,
                                        onPressed: () => _extendStay(guest),
                                      ),
                                      _GuestAction(
                                        label: 'Move Room',
                                        icon: Icons.swap_horiz,
                                        onPressed: () => _moveRoom(guest),
                                      ),
                                      _GuestAction(
                                        label: 'Add Charge',
                                        icon: Icons.add_card,
                                        onPressed: () => _addCharge(guest),
                                      ),
                                      _GuestAction(
                                        label: 'Checkout',
                                        icon: Icons.logout,
                                        onPressed: () => _checkout(guest),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
              _InHousePaginationControls(
                page: _page,
                pageCount: pageCount,
                onPageChanged: (page) => setState(() => _page = page),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _GuestAction extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  const _GuestAction({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: onPressed,
    icon: Icon(icon, size: 16),
    label: Text(label),
  );
}

class _InHousePaginationControls extends StatelessWidget {
  final int page;
  final int pageCount;
  final ValueChanged<int> onPageChanged;

  const _InHousePaginationControls({
    required this.page,
    required this.pageCount,
    required this.onPageChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            onPressed: page > 0 ? () => onPageChanged(page - 1) : null,
            icon: const Icon(Icons.chevron_left),
            tooltip: 'Previous page',
          ),
          for (var i = 0; i < pageCount; i++)
            TextButton(
              onPressed: i == page ? null : () => onPageChanged(i),
              child: Text('${i + 1}'),
            ),
          IconButton(
            onPressed: page + 1 < pageCount
                ? () => onPageChanged(page + 1)
                : null,
            icon: const Icon(Icons.chevron_right),
            tooltip: 'Next page',
          ),
        ],
      ),
    );
  }
}
