import 'package:flutter/material.dart';
import 'package:hotel_ui/models/change_request.dart';

import '../models/hotel_models.dart';
import '../widgets/paginated_list_view.dart';

class CheckoutScreen extends StatefulWidget {
  final List<GuestReservation> reservations;
  final List<FolioLineItem> folioItems;
  final PropertyCatalog catalog;

  final Future<void> Function(CheckoutRequest request) onCheckout;

  const CheckoutScreen({
    super.key,
    required this.reservations,
    required this.folioItems,
    required this.catalog,
    required this.onCheckout,
  });

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  void _openCheckoutSheet(GuestReservation guest, double balance) {
    String paymentMethod = widget.catalog.paymentMethods.isNotEmpty
        ? widget.catalog.paymentMethods.first
        : 'UPI';

    bool disableKey = true;
    bool releaseRoom = true;
    bool markRoomDirty = true;
    bool createHousekeepingTask = true;

    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Checkout Guest',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),

                    const SizedBox(height: 16),

                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const CircleAvatar(child: Icon(Icons.person)),
                      title: Text(guest.guestName),
                      subtitle: Text('Room ${guest.roomNumber ?? "-"}'),
                    ),

                    const Divider(),

                    DropdownButtonFormField<String>(
                      value: paymentMethod,
                      decoration: const InputDecoration(
                        labelText: 'Settlement Method',
                        border: OutlineInputBorder(),
                      ),
                      items: widget.catalog.paymentMethods
                          .map(
                            (m) => DropdownMenuItem(value: m, child: Text(m)),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          setModalState(() => paymentMethod = v);
                        }
                      },
                    ),

                    const SizedBox(height: 16),

                    CheckboxListTile(
                      value: disableKey,
                      title: const Text('Disable NFC Key'),
                      onChanged: (v) {
                        setModalState(() => disableKey = v ?? true);
                      },
                    ),

                    CheckboxListTile(
                      value: releaseRoom,
                      title: const Text('Release Room'),
                      onChanged: (v) {
                        setModalState(() => releaseRoom = v ?? true);
                      },
                    ),

                    CheckboxListTile(
                      value: markRoomDirty,
                      title: const Text('Mark Room Dirty'),
                      onChanged: (v) {
                        setModalState(() => markRoomDirty = v ?? true);
                      },
                    ),

                    CheckboxListTile(
                      value: createHousekeepingTask,
                      title: const Text('Create Housekeeping Task'),
                      onChanged: (v) {
                        setModalState(() => createHousekeepingTask = v ?? true);
                      },
                    ),

                    const SizedBox(height: 12),

                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          const Text('Outstanding Balance'),
                          const SizedBox(height: 8),
                          Text(
                            '₹${balance.toStringAsFixed(0)}',
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton.icon(
                        icon: const Icon(Icons.logout),
                        label: const Text('Complete Checkout'),
                        onPressed: () async {
                          Navigator.pop(ctx);

                          await widget.onCheckout(
                            CheckoutRequest(
                              reservationId: guest.id,
                              paymentMethod: paymentMethod,
                              disableDigitalKey: disableKey,
                              releaseRoom: releaseRoom,
                              markRoomDirty: markRoomDirty,
                              createHousekeepingTask: createHousekeepingTask,
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final checkedInGuests = widget.reservations
        .where((e) => e.stage.trim().toLowerCase() == 'checked-in')
        .toList();

    if (checkedInGuests.isEmpty) {
      return const Center(
        child: Text(
          'No checked-in guests available for checkout.',
          style: TextStyle(color: Color(0xFF64748B)),
        ),
      );
    }

    return PaginatedListView<GuestReservation>(
      items: checkedInGuests,
      searchHint: 'Search guest, room, or confirmation',
      emptyMessage: 'No checkout guests match the search.',
      searchPredicate: (guest, query) =>
          guest.guestName.toLowerCase().contains(query) ||
          guest.confirmationCode.toLowerCase().contains(query) ||
          (guest.roomNumber?.toLowerCase().contains(query) ?? false),
      padding: const EdgeInsets.all(16),
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, guest) {
        final items = widget.folioItems
            .where((e) => e.reservationId == guest.id)
            .toList();

        final balance = items.fold<double>(0, (sum, item) => sum + item.amount);

        return Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  guest.guestName,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  'Room ${guest.roomNumber ?? "-"} • ${guest.confirmationCode}',
                  style: const TextStyle(color: Color(0xFF64748B)),
                ),

                const SizedBox(height: 4),

                Text(
                  '${guest.checkInDate} → ${guest.checkOutDate}',
                  style: const TextStyle(color: Color(0xFF64748B)),
                ),

                const Divider(height: 24),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Balance Due'),
                    Text(
                      '₹${balance.toStringAsFixed(0)}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFB45309),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: FilledButton.icon(
                    onPressed: () {
                      _openCheckoutSheet(guest, balance);
                    },
                    icon: const Icon(Icons.logout),
                    label: const Text('Checkout'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
