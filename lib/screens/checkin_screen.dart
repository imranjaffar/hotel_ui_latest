import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/hotel_models.dart';
import '../widgets/paginated_list_view.dart';

class CheckInScreen extends StatelessWidget {
  final List<GuestReservation> reservations;
  final PropertyCatalog catalog;
  final Future<void> Function({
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
  })
  onCreateReservation;
  final Future<void> Function(String reservationId) onAutoCheckIn;

  const CheckInScreen({
    super.key,
    required this.reservations,
    required this.catalog,
    required this.onCreateReservation,
    required this.onAutoCheckIn,
  });

  Widget _buildCategoryThumb(String? src) {
    final trimmed = src?.trim() ?? '';
    final fallback = Container(
      width: 56,
      height: 44,
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: const Icon(Icons.bed_outlined, size: 18, color: Color(0xFF94A3B8)),
    );
    if (trimmed.isEmpty) return fallback;
    if (trimmed.startsWith('data:image/') && trimmed.contains(',')) {
      try {
        return ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.memory(
            base64Decode(trimmed.split(',').last),
            width: 56,
            height: 44,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => fallback,
          ),
        );
      } catch (_) {
        return fallback;
      }
    }
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.network(
          trimmed,
          width: 56,
          height: 44,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => fallback,
        ),
      );
    }
    return fallback;
  }

  void _openNewBookingSheet(BuildContext context) {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController(text: '+91 ');
    final emailCtrl = TextEditingController();
    final idLast4Ctrl = TextEditingController();
    final gstinCtrl = TextEditingController();
    final nightsCtrl = TextEditingController(text: '2');
    final rateCtrl = TextEditingController();

    String selectedTier = 'Any Available';
    String selectedIdType = catalog.idTypes.isNotEmpty
        ? catalog.idTypes.first
        : 'Aadhaar Card';
    String selectedLoyalty = catalog.loyaltyTiers.isNotEmpty
        ? catalog.loyaltyTiers.first
        : 'Member';
    String selectedSource = catalog.bookingSources.isNotEmpty
        ? catalog.bookingSources.first
        : 'Walk-in';

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'New Guest Reservation',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(ctx).pop(),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Guest Full Name *',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: phoneCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Phone',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: nightsCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Nights',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: emailCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Email (Optional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      value: selectedTier,
                      decoration: const InputDecoration(
                        labelText: 'Room Category (Optional)',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: 'Any Available',
                          child: Text('Any Available Tier (No restriction)'),
                        ),
                        ...catalog.roomTiers.map(
                          (t) => DropdownMenuItem(
                            value: t.name,
                            child: Text(
                              '${t.name} (₹${t.defaultRate.toStringAsFixed(0)})',
                            ),
                          ),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null)
                          setModalState(() => selectedTier = val);
                      },
                    ),
                    Builder(
                      builder: (_) {
                        final matched = catalog.roomTiers
                            .where((t) => t.name == selectedTier)
                            .toList();
                        final tierDef = matched.isNotEmpty
                            ? matched.first
                            : null;
                        if (tierDef == null ||
                            (tierDef.image ?? '').trim().isEmpty) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: const Color(0xFFE2E8F0),
                              ),
                            ),
                            child: Row(
                              children: [
                                _buildCategoryThumb(tierDef.image),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        tierDef.name,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      Text(
                                        '₹${tierDef.defaultRate.toStringAsFixed(0)}/night · ${tierDef.defaultSqm} sqm · Max ${tierDef.defaultMaxGuests}',
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: Color(0xFF64748B),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: rateCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Custom Nightly Rate ₹ (Optional override)',
                        prefixText: '₹ ',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: selectedIdType,
                            decoration: const InputDecoration(
                              labelText: 'KYC ID Type',
                              border: OutlineInputBorder(),
                            ),
                            items: catalog.idTypes
                                .map(
                                  (t) => DropdownMenuItem(
                                    value: t,
                                    child: Text(t),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) {
                              if (val != null)
                                setModalState(() => selectedIdType = val);
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: idLast4Ctrl,
                            decoration: const InputDecoration(
                              labelText: 'ID Last 4',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: selectedSource,
                            decoration: const InputDecoration(
                              labelText: 'Booking Source',
                              border: OutlineInputBorder(),
                            ),
                            items: catalog.bookingSources
                                .map(
                                  (s) => DropdownMenuItem(
                                    value: s,
                                    child: Text(s),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) {
                              if (val != null)
                                setModalState(() => selectedSource = val);
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: selectedLoyalty,
                            decoration: const InputDecoration(
                              labelText: 'Loyalty Tier',
                              border: OutlineInputBorder(),
                            ),
                            items: catalog.loyaltyTiers
                                .map(
                                  (l) => DropdownMenuItem(
                                    value: l,
                                    child: Text(l),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) {
                              if (val != null)
                                setModalState(() => selectedLoyalty = val);
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: gstinCtrl,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Guest Corporate GSTIN (Optional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: FilledButton(
                        onPressed: () async {
                          final guestName = nameCtrl.text.trim();
                          if (guestName.isEmpty) return;
                          Navigator.of(ctx).pop();
                          await onCreateReservation(
                            guestName: guestName,
                            guestPhone: phoneCtrl.text.trim(),
                            guestEmail: emailCtrl.text.trim(),
                            idType: selectedIdType,
                            idLast4: idLast4Ctrl.text.trim().isEmpty
                                ? null
                                : idLast4Ctrl.text.trim(),
                            companyGstin: gstinCtrl.text.trim().isEmpty
                                ? null
                                : gstinCtrl.text.trim().toUpperCase(),
                            loyaltyTier: selectedLoyalty,
                            source: selectedSource,
                            roomTier: selectedTier,
                            nights: int.tryParse(nightsCtrl.text.trim()) ?? 2,
                            nightlyRate: double.tryParse(rateCtrl.text.trim()),
                          );
                        },
                        child: const Text('Create Booking'),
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
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openNewBookingSheet(context),
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('New Booking'),
      ),
      body: PaginatedListView<GuestReservation>(
        items: reservations,
        searchHint: 'Search guest, room, or confirmation',
        emptyMessage: 'No bookings found.',
        searchPredicate: (res, query) =>
            res.guestName.toLowerCase().contains(query) ||
            res.confirmationCode.toLowerCase().contains(query) ||
            (res.roomNumber?.toLowerCase().contains(query) ?? false),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, res) {
          final isCheckedIn =
              res.stage.toLowerCase().contains('checked_in') ||
              res.stage.toLowerCase().contains('checked-in');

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
                    '${res.confirmationCode} · ${res.idType} · ${res.source}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF0F766E),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    res.guestName,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${res.roomTier} · Room ${res.roomNumber ?? "Auto-Assign"} · ${res.checkInDate} → ${res.checkOutDate}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF475569),
                    ),
                  ),
                  if (res.companyGstin != null &&
                      res.companyGstin!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'GSTIN: ${res.companyGstin}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF334155),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  if (isCheckedIn)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'NFC Key Active: ${res.digitalKeyCode ?? "DK-ISSUED"}',
                        style: const TextStyle(
                          color: Color(0xFF2DD4BF),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    )
                  else
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: FilledButton(
                        onPressed: () => onAutoCheckIn(res.id),
                        child: const Text('Auto-Assign Room & Issue NFC Key'),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
