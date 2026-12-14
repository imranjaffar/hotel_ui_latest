import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/hotel_models.dart';
import '../service/hotel_api_service.dart';
import 'customer_bill_sheet.dart';

class _RoomListState {
  String query = '';
  String? floor;
  String? wing;
  String? status;
  String? housekeeping;
  int page = 0;

  void resetPage() {
    page = 0;
  }
}

class _RoomFilterDropdown extends StatelessWidget {
  final String label;
  final String? value;
  final List<String> options;
  final ValueChanged<String?> onChanged;

  const _RoomFilterDropdown({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 150,
      child: DropdownButtonFormField<String>(
        initialValue: value,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          isDense: true,
        ),
        items: [
          const DropdownMenuItem<String>(value: null, child: Text('All')),
          ...options.map(
            (option) =>
                DropdownMenuItem<String>(value: option, child: Text(option)),
          ),
        ],
        onChanged: onChanged,
      ),
    );
  }
}

class _PaginationControls extends StatelessWidget {
  final int page;
  final int pageCount;
  final ValueChanged<int> onPageChanged;

  const _PaginationControls({
    required this.page,
    required this.pageCount,
    required this.onPageChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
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

class RoomsScreen extends StatelessWidget {
  final List<HotelRoom> rooms;
  final GstConfig gstConfig;
  final PropertyCatalog catalog;
  final Future<void> Function({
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
  })
  onCreateRoom;
  final Future<void> Function(String roomNumber) onDeleteRoom;
  final Future<void> Function(String roomNumber, String nextHk)
  onToggleHousekeeping;
  final Future<void> Function(
    String roomNumber,
    String tier,
    String status,
    String housekeeping,
    double rate,
    int? gstOverride,
    bool clearGst,
    String wing,
    String attendant, {
    String? image,
  })
  onEditRoom;
  final Future<void> Function(Map<String, dynamic> patch) onUpdateCatalog;
  final bool canManageRooms;
  final bool canManageHousekeeping;

  const RoomsScreen({
    super.key,
    required this.rooms,
    required this.gstConfig,
    required this.catalog,
    required this.onCreateRoom,
    required this.onDeleteRoom,
    required this.onToggleHousekeeping,
    required this.onEditRoom,
    required this.onUpdateCatalog,
    this.canManageRooms = true,
    this.canManageHousekeeping = true,
  });

  List<String> _mergeOptions(List<String> base, String current) {
    final out = <String>[...base.where((e) => e.trim().isNotEmpty)];
    if (current.trim().isNotEmpty &&
        !out.any((e) => e.toLowerCase() == current.trim().toLowerCase())) {
      out.add(current.trim());
    }
    return out;
  }

  String? _resolveRoomPhoto(HotelRoom room) {
    if (room.image != null && room.image!.trim().isNotEmpty) {
      return room.image!.trim();
    }
    for (final t in catalog.roomTiers) {
      if (t.name.toLowerCase() == room.tier.toLowerCase() &&
          t.image != null &&
          t.image!.trim().isNotEmpty) {
        return t.image!.trim();
      }
    }
    final wingPhoto = catalog.wingPhotos[room.wing];
    if (wingPhoto != null && wingPhoto.trim().isNotEmpty) {
      return wingPhoto.trim();
    }
    return null;
  }

  Widget _buildPhotoThumb(
    String? src, {
    double width = 62,
    double height = 56,
  }) {
    final trimmed = src?.trim() ?? '';
    Widget fallback = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: const Icon(Icons.bed_outlined, color: Color(0xFF94A3B8), size: 22),
    );

    if (trimmed.isEmpty) return fallback;

    if (trimmed.startsWith('data:image/') && trimmed.contains(',')) {
      try {
        final bytes = base64Decode(trimmed.split(',').last);
        return ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.memory(
            bytes,
            width: width,
            height: height,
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
        borderRadius: BorderRadius.circular(10),
        child: Image.network(
          trimmed,
          width: width,
          height: height,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => fallback,
        ),
      );
    }

    return fallback;
  }

  void _openAddTierSheet(BuildContext context) {
    final nameCtrl = TextEditingController();
    final rateCtrl = TextEditingController(text: '7500');
    final rackCtrl = TextEditingController(text: '8500');
    final sqmCtrl = TextEditingController(text: '40');
    final maxGuestsCtrl = TextEditingController(text: '2');
    final photoCtrl = TextEditingController();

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
                          'Add Room Tier / Category',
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
                        labelText: 'Category / Tier Name *',
                        hintText: 'e.g. Garden Villa',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: rateCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Default Rate (₹)',
                              prefixText: '₹ ',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: rackCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Rack Rate (₹)',
                              prefixText: '₹ ',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: sqmCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Area (sqm)',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: maxGuestsCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Max Guests',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _buildPhotoThumb(photoCtrl.text, width: 54, height: 48),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: photoCtrl,
                            onChanged: (_) => setModalState(() {}),
                            decoration: const InputDecoration(
                              labelText: 'Category Photo URL (optional)',
                              hintText: 'https://...',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: FilledButton(
                        onPressed: () async {
                          final cleanName = nameCtrl.text.trim();
                          if (cleanName.isEmpty) return;
                          final rate =
                              double.tryParse(rateCtrl.text.trim()) ?? 7500;
                          final rack =
                              double.tryParse(rackCtrl.text.trim()) ??
                              (rate * 1.15);
                          final sqm = int.tryParse(sqmCtrl.text.trim()) ?? 40;
                          final maxG =
                              int.tryParse(maxGuestsCtrl.text.trim()) ?? 2;
                          final img = photoCtrl.text.trim();
                          if (catalog.roomTiers.any(
                            (t) =>
                                t.name.toLowerCase() == cleanName.toLowerCase(),
                          )) {
                            Navigator.of(ctx).pop();
                            return;
                          }
                          final nextTiers = [
                            ...catalog.roomTiers.map((t) => t.toJson()),
                            {
                              'name': cleanName,
                              'defaultRate': rate.round(),
                              'rackRate': rack.round(),
                              'defaultSqm': sqm,
                              'defaultMaxGuests': maxG,
                              if (img.isNotEmpty) 'image': img,
                            },
                          ];
                          Navigator.of(ctx).pop();
                          await onUpdateCatalog({'roomTiers': nextTiers});
                        },
                        child: const Text('Save Room Category'),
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

  void _openCreateRoomSheet(BuildContext context) {
    final numberCtrl = TextEditingController();
    final floorCtrl = TextEditingController(text: '1');
    final customTierCtrl = TextEditingController();
    final customWingCtrl = TextEditingController();
    final customWingPhotoCtrl = TextEditingController();
    final customAttendantCtrl = TextEditingController();

    final tierOptions = catalog.roomTiers.map((t) => t.name).toList();
    String selectedTier = tierOptions.isNotEmpty
        ? tierOptions.first
        : '__custom__';
    final firstDef = catalog.roomTiers.isNotEmpty
        ? catalog.roomTiers.first
        : null;

    final rateCtrl = TextEditingController(
      text: (firstDef?.defaultRate ?? 6500).toStringAsFixed(0),
    );
    final sqmCtrl = TextEditingController(
      text: (firstDef?.defaultSqm ?? 36).toString(),
    );
    final maxGuestsCtrl = TextEditingController(
      text: (firstDef?.defaultMaxGuests ?? 2).toString(),
    );
    final imageCtrl = TextEditingController(text: firstDef?.image ?? '');

    final cleanWings = catalog.wings.where((w) => w.trim().isNotEmpty).toList();
    String selectedWing = !catalog.showHotelWing
        ? ''
        : (cleanWings.isNotEmpty ? cleanWings.first : '');
    String selectedStatus = catalog.roomStatuses.isNotEmpty
        ? catalog.roomStatuses.first
        : 'Available';
    String selectedHk = catalog.housekeepingStates.isNotEmpty
        ? catalog.housekeepingStates.first
        : 'Inspected';
    String selectedAttendant = catalog.attendants.isNotEmpty
        ? catalog.attendants.first
        : '__custom__';
    int? selectedGstOverride;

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
            final slabChoices = <int?>[null, ...catalog.gstSlabsPct];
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
                          'Create New Room',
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
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: numberCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Room Number *',
                              hintText: 'e.g. 401',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: floorCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Floor',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: selectedTier,
                      decoration: const InputDecoration(
                        labelText: 'Room Category / Tier',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        ...tierOptions.map(
                          (t) => DropdownMenuItem(value: t, child: Text(t)),
                        ),
                        const DropdownMenuItem(
                          value: '__custom__',
                          child: Text('+ New Room Category...'),
                        ),
                      ],
                      onChanged: (val) {
                        if (val == null) return;
                        setModalState(() {
                          selectedTier = val;
                          if (val != '__custom__') {
                            final matched = catalog.roomTiers
                                .where((t) => t.name == val)
                                .toList();
                            if (matched.isNotEmpty) {
                              rateCtrl.text = matched.first.defaultRate
                                  .toStringAsFixed(0);
                              sqmCtrl.text = matched.first.defaultSqm
                                  .toString();
                              maxGuestsCtrl.text = matched
                                  .first
                                  .defaultMaxGuests
                                  .toString();
                              if ((matched.first.image ?? '').isNotEmpty) {
                                imageCtrl.text = matched.first.image!;
                              }
                            }
                          }
                        });
                      },
                    ),
                    if (selectedTier == '__custom__') ...[
                      const SizedBox(height: 10),
                      TextField(
                        controller: customTierCtrl,
                        decoration: const InputDecoration(
                          labelText: 'New Category Name',
                          hintText: 'e.g. Garden Villa',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: rateCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Nightly Tariff (₹)',
                              prefixText: '₹ ',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DropdownButtonFormField<int?>(
                            value: selectedGstOverride,
                            decoration: const InputDecoration(
                              labelText: 'GST Mode',
                              border: OutlineInputBorder(),
                            ),
                            items: slabChoices
                                .map(
                                  (pct) => DropdownMenuItem<int?>(
                                    value: pct,
                                    child: Text(
                                      pct == null ? 'Auto Slab' : '$pct% Pin',
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) =>
                                setModalState(() => selectedGstOverride = val),
                          ),
                        ),
                      ],
                    ),
                    if (catalog.showHotelWing) ...[
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Hotel Wing (Optional)',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          TextButton(
                            onPressed: () async {
                              Navigator.of(ctx).pop();
                              await onUpdateCatalog({'showHotelWing': false});
                            },
                            child: const Text(
                              'Remove wing option',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: Color(0xFFB91C1C),
                              ),
                            ),
                          ),
                        ],
                      ),
                      DropdownButtonFormField<String>(
                        value: selectedWing,
                        decoration: const InputDecoration(
                          labelText: 'Wing / Zone',
                          border: OutlineInputBorder(),
                        ),
                        items: [
                          const DropdownMenuItem(
                            value: '',
                            child: Text('No Wing'),
                          ),
                          ...cleanWings.map(
                            (w) => DropdownMenuItem(value: w, child: Text(w)),
                          ),
                          const DropdownMenuItem(
                            value: '__custom__',
                            child: Text('+ Custom Wing...'),
                          ),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setModalState(() {
                              selectedWing = val;
                              final wp = catalog.wingPhotos[val];
                              if (wp != null &&
                                  wp.isNotEmpty &&
                                  imageCtrl.text.trim().isEmpty) {
                                imageCtrl.text = wp;
                              }
                            });
                          }
                        },
                      ),
                      if (selectedWing == '__custom__') ...[
                        const SizedBox(height: 10),
                        TextField(
                          controller: customWingCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Custom Wing Name',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: customWingPhotoCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Wing Photo URL (optional)',
                            hintText: 'https://...',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ],
                    ],
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _buildPhotoThumb(imageCtrl.text, width: 54, height: 48),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: imageCtrl,
                            onChanged: (_) => setModalState(() {}),
                            decoration: const InputDecoration(
                              labelText: 'Room / Category Photo URL (optional)',
                              hintText: 'https://...',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: selectedStatus,
                            decoration: const InputDecoration(
                              labelText: 'Initial Status',
                              border: OutlineInputBorder(),
                            ),
                            items: catalog.roomStatuses
                                .map(
                                  (s) => DropdownMenuItem(
                                    value: s,
                                    child: Text(s),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) {
                              if (val != null)
                                setModalState(() => selectedStatus = val);
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: selectedHk,
                            decoration: const InputDecoration(
                              labelText: 'Housekeeping',
                              border: OutlineInputBorder(),
                            ),
                            items: catalog.housekeepingStates
                                .map(
                                  (h) => DropdownMenuItem(
                                    value: h,
                                    child: Text(h),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) {
                              if (val != null)
                                setModalState(() => selectedHk = val);
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: sqmCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Area (sqm)',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: maxGuestsCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Max Guests',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: selectedAttendant,
                      decoration: const InputDecoration(
                        labelText: 'Assigned Attendant',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        ...catalog.attendants.map(
                          (a) => DropdownMenuItem(value: a, child: Text(a)),
                        ),
                        const DropdownMenuItem(
                          value: '__custom__',
                          child: Text('+ Custom Attendant...'),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null)
                          setModalState(() => selectedAttendant = val);
                      },
                    ),
                    if (selectedAttendant == '__custom__') ...[
                      const SizedBox(height: 10),
                      TextField(
                        controller: customAttendantCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Custom Attendant Name',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: FilledButton(
                        onPressed: () async {
                          final numText = numberCtrl.text.trim();
                          final tierText = selectedTier == '__custom__'
                              ? customTierCtrl.text.trim()
                              : selectedTier;
                          final wingText = !catalog.showHotelWing
                              ? ''
                              : (selectedWing == '__custom__'
                                    ? customWingCtrl.text.trim()
                                    : selectedWing);
                          final wingPhotoText = customWingPhotoCtrl.text.trim();
                          final attendantText =
                              selectedAttendant == '__custom__'
                              ? customAttendantCtrl.text.trim()
                              : selectedAttendant;
                          final parsedRate = double.tryParse(
                            rateCtrl.text.trim(),
                          );
                          final imgText = imageCtrl.text.trim();
                          if (numText.isEmpty ||
                              tierText.isEmpty ||
                              parsedRate == null)
                            return;

                          Navigator.of(ctx).pop();
                          if (catalog.showHotelWing &&
                              wingText.isNotEmpty &&
                              wingPhotoText.isNotEmpty) {
                            await onUpdateCatalog({
                              'wingPhotos': {
                                ...catalog.wingPhotos,
                                wingText: wingPhotoText,
                              },
                            });
                          }
                          await onCreateRoom(
                            number: numText,
                            floor: int.tryParse(floorCtrl.text.trim()) ?? 1,
                            wing: wingText,
                            tier: tierText,
                            nightlyRate: parsedRate,
                            gstRateOverride: selectedGstOverride,
                            maxGuests:
                                int.tryParse(maxGuestsCtrl.text.trim()) ?? 2,
                            sqm: int.tryParse(sqmCtrl.text.trim()) ?? 36,
                            status: selectedStatus,
                            housekeeping: selectedHk,
                            assignedAttendant: attendantText.isEmpty
                                ? 'Unassigned'
                                : attendantText,
                            image: imgText.isNotEmpty
                                ? imgText
                                : (wingPhotoText.isNotEmpty
                                      ? wingPhotoText
                                      : null),
                          );
                        },
                        child: const Text('Create Room'),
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

  void _openEditRoomSheet(BuildContext context, HotelRoom room) {
    final rateController = TextEditingController(
      text: room.nightlyRate.toStringAsFixed(0),
    );
    final customTierCtrl = TextEditingController();
    final customWingCtrl = TextEditingController();
    final customAttendantCtrl = TextEditingController();
    final imageCtrl = TextEditingController(text: room.image ?? '');

    final tierOptions = _mergeOptions(
      catalog.roomTiers.map((t) => t.name).toList(),
      room.tier,
    );
    final wingOptions = _mergeOptions(catalog.wings, room.wing);
    final statusOptions = _mergeOptions(catalog.roomStatuses, room.status);
    final hkOptions = _mergeOptions(
      catalog.housekeepingStates,
      room.housekeeping,
    );
    final attendantOptions = _mergeOptions(
      catalog.attendants,
      room.assignedAttendant,
    );

    String selectedTier = room.tier;
    String selectedWing = room.wing;
    String selectedStatus = room.status;
    String selectedHk = room.housekeeping;
    String selectedAttendant = room.assignedAttendant;
    int? selectedGstOverride = room.gstRateOverridePct;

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
            final parsedRate =
                double.tryParse(rateController.text.trim()) ?? room.nightlyRate;
            final effectiveGst = HotelApiService.getGstSlabPercent(
              parsedRate,
              config: gstConfig,
              overridePct: selectedGstOverride,
            );
            final slabChoices = <int?>[
              null,
              ...{
                ...catalog.gstSlabsPct,
                if (selectedGstOverride != null) selectedGstOverride,
              },
            ];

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
                        Text(
                          'Edit Room ${room.number}',
                          style: const TextStyle(
                            fontSize: 16,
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
                    DropdownButtonFormField<String>(
                      value: selectedTier,
                      decoration: const InputDecoration(
                        labelText: 'Room Category / Tier',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        ...tierOptions.map(
                          (t) => DropdownMenuItem(value: t, child: Text(t)),
                        ),
                        const DropdownMenuItem(
                          value: '__custom__',
                          child: Text('+ Custom Category...'),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null)
                          setModalState(() => selectedTier = val);
                      },
                    ),
                    if (selectedTier == '__custom__') ...[
                      const SizedBox(height: 10),
                      TextField(
                        controller: customTierCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Custom Category Name',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextField(
                      controller: rateController,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setModalState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Nightly Tariff (INR ₹)',
                        border: OutlineInputBorder(),
                        prefixText: '₹ ',
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int?>(
                      value: selectedGstOverride,
                      decoration: const InputDecoration(
                        labelText: 'GST Rate Mode',
                        border: OutlineInputBorder(),
                      ),
                      items: slabChoices
                          .map(
                            (pct) => DropdownMenuItem<int?>(
                              value: pct,
                              child: Text(
                                pct == null
                                    ? 'Auto Indian GST Slab'
                                    : '$pct% GST Override',
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (val) =>
                          setModalState(() => selectedGstOverride = val),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Effective GST: $effectiveGst% (CGST ${(effectiveGst / 2).toStringAsFixed(1)}% + SGST ${(effectiveGst / 2).toStringAsFixed(1)}%)',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF0F766E),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: selectedStatus,
                            decoration: const InputDecoration(
                              labelText: 'Status',
                              border: OutlineInputBorder(),
                            ),
                            items: statusOptions
                                .map(
                                  (s) => DropdownMenuItem(
                                    value: s,
                                    child: Text(s),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) {
                              if (val != null)
                                setModalState(() => selectedStatus = val);
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: selectedHk,
                            decoration: const InputDecoration(
                              labelText: 'Housekeeping',
                              border: OutlineInputBorder(),
                            ),
                            items: hkOptions
                                .map(
                                  (h) => DropdownMenuItem(
                                    value: h,
                                    child: Text(h),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) {
                              if (val != null)
                                setModalState(() => selectedHk = val);
                            },
                          ),
                        ),
                      ],
                    ),
                    if (catalog.showHotelWing) ...[
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: selectedWing,
                        decoration: const InputDecoration(
                          labelText: 'Hotel Wing',
                          border: OutlineInputBorder(),
                        ),
                        items: [
                          const DropdownMenuItem(
                            value: '',
                            child: Text('No Wing'),
                          ),
                          ...wingOptions.map(
                            (w) => DropdownMenuItem(value: w, child: Text(w)),
                          ),
                          const DropdownMenuItem(
                            value: '__custom__',
                            child: Text('+ Custom Wing...'),
                          ),
                        ],
                        onChanged: (val) {
                          if (val != null)
                            setModalState(() => selectedWing = val);
                        },
                      ),
                      if (selectedWing == '__custom__') ...[
                        const SizedBox(height: 10),
                        TextField(
                          controller: customWingCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Custom Wing Name',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ],
                    ],
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _buildPhotoThumb(imageCtrl.text, width: 54, height: 48),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: imageCtrl,
                            onChanged: (_) => setModalState(() {}),
                            decoration: const InputDecoration(
                              labelText: 'Room Photo URL',
                              hintText: 'https://...',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: selectedAttendant,
                      decoration: const InputDecoration(
                        labelText: 'Assigned Attendant',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        ...attendantOptions.map(
                          (a) => DropdownMenuItem(value: a, child: Text(a)),
                        ),
                        const DropdownMenuItem(
                          value: '__custom__',
                          child: Text('+ Custom Attendant...'),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null)
                          setModalState(() => selectedAttendant = val);
                      },
                    ),
                    if (selectedAttendant == '__custom__') ...[
                      const SizedBox(height: 10),
                      TextField(
                        controller: customAttendantCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Custom Attendant Name',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: FilledButton(
                        onPressed: () async {
                          final nextRate = double.tryParse(
                            rateController.text.trim(),
                          );
                          if (nextRate == null || nextRate < 0) return;
                          final finalTier = selectedTier == '__custom__'
                              ? customTierCtrl.text.trim()
                              : selectedTier;
                          final finalWing = !catalog.showHotelWing
                              ? room.wing
                              : (selectedWing == '__custom__'
                                    ? customWingCtrl.text.trim()
                                    : selectedWing);
                          final finalAttendant =
                              selectedAttendant == '__custom__'
                              ? customAttendantCtrl.text.trim()
                              : selectedAttendant;

                          Navigator.of(ctx).pop();
                          await onEditRoom(
                            room.number,
                            finalTier.isEmpty ? room.tier : finalTier,
                            selectedStatus,
                            selectedHk,
                            nextRate,
                            selectedGstOverride,
                            selectedGstOverride == null,
                            finalWing,
                            finalAttendant.isEmpty
                                ? room.assignedAttendant
                                : finalAttendant,
                            image: imageCtrl.text.trim(),
                          );
                        },
                        child: const Text('Save Room Changes'),
                      ),
                    ),
                    if (!room.status.toLowerCase().contains('occupied')) ...[
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        height: 44,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFB91C1C),
                          ),
                          onPressed: () async {
                            Navigator.of(ctx).pop();
                            await onDeleteRoom(room.number);
                          },
                          icon: const Icon(Icons.delete_outline, size: 18),
                          label: const Text('Remove Room from Inventory'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  String _nextHousekeepingState(String current) {
    final states = catalog.housekeepingStates;
    if (states.isEmpty) {
      return current.toLowerCase().contains('inspected')
          ? 'Dirty'
          : 'Inspected';
    }
    final idx = states.indexWhere(
      (s) => s.toLowerCase() == current.toLowerCase(),
    );
    if (idx < 0) return states.first;
    return states[(idx + 1) % states.length];
  }

  @override
  Widget build(BuildContext context) {
    final listState = _RoomListState();
    return StatefulBuilder(
      builder: (context, setState) {
        final query = listState.query.trim().toLowerCase();
        final filteredRooms = rooms.where((room) {
          final matchesQuery =
              query.isEmpty ||
              room.number.toLowerCase().contains(query) ||
              room.tier.toLowerCase().contains(query);
          final matchesFloor =
              listState.floor == null ||
              room.floor.toString() == listState.floor;
          final matchesWing =
              listState.wing == null ||
              room.wing.toLowerCase() == listState.wing!.toLowerCase();
          final matchesStatus =
              listState.status == null ||
              room.status.toLowerCase() == listState.status!.toLowerCase();
          final matchesHousekeeping =
              listState.housekeeping == null ||
              room.housekeeping.toLowerCase() ==
                  listState.housekeeping!.toLowerCase();
          return matchesQuery &&
              matchesFloor &&
              matchesWing &&
              matchesStatus &&
              matchesHousekeeping;
        }).toList();
        final pageCount = filteredRooms.isEmpty
            ? 1
            : (filteredRooms.length / 20).ceil();
        if (listState.page >= pageCount) listState.page = pageCount - 1;
        final pageStart = listState.page * 20;
        final pageRooms = filteredRooms.skip(pageStart).take(20).toList();
        final floors =
            rooms.map((room) => room.floor.toString()).toSet().toList()..sort();
        final wings = rooms.map((room) => room.wing).toSet().toList()..sort();
        final statuses = rooms.map((room) => room.status).toSet().toList()
          ..sort();
        final housekeepingStates =
            rooms.map((room) => room.housekeeping).toSet().toList()..sort();

        return Scaffold(
          backgroundColor: Colors.transparent,
          floatingActionButton: canManageRooms
              ? FloatingActionButton.extended(
                  onPressed: () => _openCreateRoomSheet(context),
                  icon: const Icon(Icons.add),
                  label: const Text('New Room'),
                )
              : null,
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${filteredRooms.length} of ${rooms.length} Rooms · ${catalog.roomTiers.length} Categories',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF475569),
                      ),
                    ),
                    if (canManageRooms)
                      FilledButton.tonalIcon(
                        onPressed: () => _openAddTierSheet(context),
                        icon: const Icon(Icons.layers_outlined, size: 16),
                        label: const Text('Add Room Tier'),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: TextField(
                  onChanged: (value) {
                    listState.query = value;
                    listState.resetPage();
                    setState(() {});
                  },
                  decoration: const InputDecoration(
                    hintText: 'Search room number or tier',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _RoomFilterDropdown(
                      label: 'Floor',
                      value: listState.floor,
                      options: floors,
                      onChanged: (value) {
                        listState.floor = value;
                        listState.resetPage();
                        setState(() {});
                      },
                    ),
                    _RoomFilterDropdown(
                      label: 'Wing',
                      value: listState.wing,
                      options: wings,
                      onChanged: (value) {
                        listState.wing = value;
                        listState.resetPage();
                        setState(() {});
                      },
                    ),
                    _RoomFilterDropdown(
                      label: 'Status',
                      value: listState.status,
                      options: statuses,
                      onChanged: (value) {
                        listState.status = value;
                        listState.resetPage();
                        setState(() {});
                      },
                    ),
                    _RoomFilterDropdown(
                      label: 'Housekeeping',
                      value: listState.housekeeping,
                      options: housekeepingStates,
                      onChanged: (value) {
                        listState.housekeeping = value;
                        listState.resetPage();
                        setState(() {});
                      },
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  children: [
                    Expanded(
                      child: pageRooms.isEmpty
                          ? const Center(
                              child: Text('No rooms match the filters.'),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                              itemCount: pageRooms.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final room = pageRooms[index];
                                final gstPct =
                                    HotelApiService.getGstSlabPercent(
                                      room.nightlyRate,
                                      config: gstConfig,
                                      overridePct: room.gstRateOverridePct,
                                    );
                                final gstTag = room.gstRateOverridePct != null
                                    ? '$gstPct% Override'
                                    : '$gstPct% Slab';
                                final wingLabel =
                                    catalog.showHotelWing &&
                                        room.wing.trim().isNotEmpty
                                    ? '${room.wing} · '
                                    : '';
                                final photoSrc = _resolveRoomPhoto(room);

                                return Card(
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    side: const BorderSide(
                                      color: Color(0xFFE2E8F0),
                                    ),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 12,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            _buildPhotoThumb(
                                              photoSrc,
                                              width: 64,
                                              height: 58,
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    'Room ${room.number} · ${formatBillTier(room.tier)}',
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      fontSize: 15,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    '$wingLabel${HotelApiService.formatInr(room.nightlyRate)}/nt ($gstTag GST) · ${room.status}',
                                                    style: const TextStyle(
                                                      fontSize: 12,
                                                      color: Color(0xFF475569),
                                                    ),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    'Attendant: ${room.assignedAttendant} · ${room.sqm} sqm · Max ${room.maxGuests} guests',
                                                    style: const TextStyle(
                                                      fontSize: 11.5,
                                                      color: Color(0xFF64748B),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            if (canManageRooms)
                                              IconButton(
                                                onPressed: () =>
                                                    _openEditRoomSheet(
                                                      context,
                                                      room,
                                                    ),
                                                icon: const Icon(
                                                  Icons.edit_outlined,
                                                ),
                                                tooltip: 'Edit Room',
                                              ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        if (canManageRooms ||
                                            canManageHousekeeping)
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.end,
                                            children: [
                                              if (canManageRooms)
                                                OutlinedButton.icon(
                                                  onPressed: () =>
                                                      _openEditRoomSheet(
                                                        context,
                                                        room,
                                                      ),
                                                  icon: const Icon(
                                                    Icons.tune,
                                                    size: 16,
                                                  ),
                                                  label: const Text('Edit'),
                                                ),
                                              if (canManageRooms &&
                                                  canManageHousekeeping)
                                                const SizedBox(width: 8),
                                              if (canManageHousekeeping)
                                                FilledButton.tonal(
                                                  onPressed: () {
                                                    final next =
                                                        _nextHousekeepingState(
                                                          room.housekeeping,
                                                        );
                                                    onToggleHousekeeping(
                                                      room.number,
                                                      next,
                                                    );
                                                  },
                                                  child: Text(
                                                    room.housekeeping,
                                                  ),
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
                    _PaginationControls(
                      page: listState.page,
                      pageCount: pageCount,
                      onPageChanged: (page) => setState(() {
                        listState.page = page;
                      }),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
