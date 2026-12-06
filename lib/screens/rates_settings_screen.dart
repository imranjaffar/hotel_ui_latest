import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/hotel_models.dart';
import '../service/hotel_api_service.dart';

class RatesSettingsScreen extends StatefulWidget {
  final PropertySnapshot snapshot;
  final Future<void> Function(String name, String gstin, String address, GstConfig cfg)
      onSavePropertySettings;
  final Future<void> Function(String tier, double rate, int? gstOverride, bool clearGst)
      onBulkUpdateTier;
  final Future<void> Function(Map<String, dynamic> patch) onUpdateCatalog;

  const RatesSettingsScreen({
    super.key,
    required this.snapshot,
    required this.onSavePropertySettings,
    required this.onBulkUpdateTier,
    required this.onUpdateCatalog,
  });

  @override
  State<RatesSettingsScreen> createState() => _RatesSettingsScreenState();
}

class _RatesSettingsScreenState extends State<RatesSettingsScreen> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _gstinCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _lowMaxCtrl;
  late final TextEditingController _midMaxCtrl;
  late final TextEditingController _midRateCtrl;
  late final TextEditingController _highRateCtrl;

  String _selectedTier = '';
  final TextEditingController _bulkRateCtrl = TextEditingController(text: '6800');
  int? _bulkGstOverride;

  String _activeCatalogKey = 'attendants';
  final TextEditingController _newChipCtrl = TextEditingController();
  final TextEditingController _newTierNameCtrl = TextEditingController();
  final TextEditingController _newTierRateCtrl = TextEditingController(text: '7500');
  final TextEditingController _newTierSqmCtrl = TextEditingController(text: '38');
  final TextEditingController _newTierGuestsCtrl = TextEditingController(text: '2');
  final TextEditingController _newTierPhotoCtrl = TextEditingController();
  final TextEditingController _newWingNameCtrl = TextEditingController();
  final TextEditingController _newWingPhotoCtrl = TextEditingController();
  final TextEditingController _newCatNameCtrl = TextEditingController();
  final TextEditingController _newCatSacCtrl = TextEditingController(text: '996331');

  @override
  void initState() {
    super.initState();
    final s = widget.snapshot;
    _nameCtrl = TextEditingController(text: s.propertyName);
    _gstinCtrl = TextEditingController(text: s.propertyGstin);
    _addressCtrl = TextEditingController(text: s.propertyAddress);
    _lowMaxCtrl = TextEditingController(text: s.gstConfig.lowSlabMaxInr.toStringAsFixed(0));
    _midMaxCtrl = TextEditingController(text: s.gstConfig.midSlabMaxInr.toStringAsFixed(0));
    _midRateCtrl = TextEditingController(text: s.gstConfig.midSlabRatePct.toString());
    _highRateCtrl = TextEditingController(text: s.gstConfig.highSlabRatePct.toString());
    final tiers = _availableTiers();
    if (tiers.isNotEmpty) {
      _selectedTier = tiers.first;
    }
  }

  List<String> _availableTiers() {
    final set = <String>{
      ...widget.snapshot.catalog.roomTiers.map((t) => t.name),
      ...widget.snapshot.rooms.map((r) => r.tier),
    };
    return set.toList();
  }

  @override
  void didUpdateWidget(covariant RatesSettingsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.snapshot.propertyGstin != widget.snapshot.propertyGstin ||
        oldWidget.snapshot.propertyName != widget.snapshot.propertyName) {
      _nameCtrl.text = widget.snapshot.propertyName;
      _gstinCtrl.text = widget.snapshot.propertyGstin;
      _addressCtrl.text = widget.snapshot.propertyAddress;
    }
    final tiers = _availableTiers();
    if (tiers.isNotEmpty && !tiers.contains(_selectedTier)) {
      _selectedTier = tiers.first;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _gstinCtrl.dispose();
    _addressCtrl.dispose();
    _lowMaxCtrl.dispose();
    _midMaxCtrl.dispose();
    _midRateCtrl.dispose();
    _highRateCtrl.dispose();
    _bulkRateCtrl.dispose();
    _newChipCtrl.dispose();
    _newTierNameCtrl.dispose();
    _newTierRateCtrl.dispose();
    _newTierSqmCtrl.dispose();
    _newTierGuestsCtrl.dispose();
    _newTierPhotoCtrl.dispose();
    _newWingNameCtrl.dispose();
    _newWingPhotoCtrl.dispose();
    _newCatNameCtrl.dispose();
    _newCatSacCtrl.dispose();
    super.dispose();
  }

  List<String> _getListForKey(String key) {
    final c = widget.snapshot.catalog;
    switch (key) {
      case 'attendants':
        return c.attendants;
      case 'roomStatuses':
        return c.roomStatuses;
      case 'housekeepingStates':
        return c.housekeepingStates;
      case 'idTypes':
        return c.idTypes;
      case 'loyaltyTiers':
        return c.loyaltyTiers;
      case 'bookingSources':
        return c.bookingSources;
      case 'paymentMethods':
        return c.paymentMethods;
      default:
        return [];
    }
  }

  Widget _buildPhotoPreview(String? src, {double width = 52, double height = 40}) {
    final trimmed = src?.trim() ?? '';
    final fallback = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: const Icon(Icons.image_outlined, size: 18, color: Color(0xFF94A3B8)),
    );
    if (trimmed.isEmpty) return fallback;
    if (trimmed.startsWith('data:image/') && trimmed.contains(',')) {
      try {
        final bytes = base64Decode(trimmed.split(',').last);
        return ClipRRect(
          borderRadius: BorderRadius.circular(8),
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
        borderRadius: BorderRadius.circular(8),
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

  Future<void> _editWingPhotoDialog(String wing, String currentUrl) async {
    final ctrl = TextEditingController(text: currentUrl);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Photo for $wing'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            labelText: 'Wing Photo URL (clear to remove)',
            hintText: 'https://...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final nextPhotos = Map<String, String>.from(widget.snapshot.catalog.wingPhotos);
              final val = ctrl.text.trim();
              if (val.isEmpty) {
                nextPhotos.remove(wing);
              } else {
                nextPhotos[wing] = val;
              }
              Navigator.of(ctx).pop();
              await widget.onUpdateCatalog({'wingPhotos': nextPhotos});
            },
            child: const Text('Save Photo'),
          ),
        ],
      ),
    );
    ctrl.dispose();
  }

  Future<void> _editTierDialog(RoomTierDef tier) async {
    final rateCtrl = TextEditingController(text: tier.defaultRate.toStringAsFixed(0));
    final rackCtrl = TextEditingController(text: tier.rackRate.toStringAsFixed(0));
    final sqmCtrl = TextEditingController(text: tier.defaultSqm.toString());
    final guestsCtrl = TextEditingController(text: tier.defaultMaxGuests.toString());
    final photoCtrl = TextEditingController(text: tier.image ?? '');

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Edit ${tier.name}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: rateCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Default Rate ₹', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: rackCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Rack Rate ₹', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: sqmCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Area m²', border: OutlineInputBorder()),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: guestsCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Max Guests', border: OutlineInputBorder()),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: photoCtrl,
                decoration: const InputDecoration(
                  labelText: 'Category Photo URL',
                  hintText: 'https://...',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              final nextTiers = widget.snapshot.catalog.roomTiers.map((t) {
                if (t.name != tier.name) return t.toJson();
                final img = photoCtrl.text.trim();
                return {
                  'name': t.name,
                  'defaultRate': (double.tryParse(rateCtrl.text.trim()) ?? t.defaultRate).round(),
                  'rackRate': (double.tryParse(rackCtrl.text.trim()) ?? t.rackRate).round(),
                  'defaultSqm': int.tryParse(sqmCtrl.text.trim()) ?? t.defaultSqm,
                  'defaultMaxGuests': int.tryParse(guestsCtrl.text.trim()) ?? t.defaultMaxGuests,
                  if (img.isNotEmpty) 'image': img,
                };
              }).toList();
              Navigator.of(ctx).pop();
              await widget.onUpdateCatalog({'roomTiers': nextTiers});
            },
            child: const Text('Save Category'),
          ),
        ],
      ),
    );
    rateCtrl.dispose();
    rackCtrl.dispose();
    sqmCtrl.dispose();
    guestsCtrl.dispose();
    photoCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final catalog = widget.snapshot.catalog;
    final tiers = _availableTiers();
    final slabChoices = <int?>[null, ...catalog.gstSlabsPct];
    final currentList = _getListForKey(_activeCatalogKey);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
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
                const Text(
                  'Bulk Room Tier Tariff & GST Override',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Update nightly tariff across every room in a category and optionally pin a GST %.',
                  style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 14),
                if (tiers.isNotEmpty)
                  DropdownButtonFormField<String>(
                    value: tiers.contains(_selectedTier) ? _selectedTier : tiers.first,
                    decoration: const InputDecoration(
                      labelText: 'Room Category',
                      border: OutlineInputBorder(),
                    ),
                    items: tiers
                        .map((t) => DropdownMenuItem<String>(value: t, child: Text(t)))
                        .toList(),
                    onChanged: (val) {
                      if (val == null) return;
                      setState(() {
                        _selectedTier = val;
                        final matching = widget.snapshot.rooms.where(
                          (r) => r.tier.toLowerCase() == val.toLowerCase(),
                        );
                        if (matching.isNotEmpty) {
                          _bulkRateCtrl.text = matching.first.nightlyRate.toStringAsFixed(0);
                        }
                      });
                    },
                  ),
                const SizedBox(height: 12),
                TextField(
                  controller: _bulkRateCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'New Nightly Tariff (₹)',
                    prefixText: '₹ ',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int?>(
                  value: _bulkGstOverride,
                  decoration: const InputDecoration(
                    labelText: 'GST Override for Tier',
                    border: OutlineInputBorder(),
                  ),
                  items: slabChoices
                      .map(
                        (pct) => DropdownMenuItem<int?>(
                          value: pct,
                          child: Text(pct == null ? 'Auto Indian GST Slab' : '$pct% GST Override'),
                        ),
                      )
                      .toList(),
                  onChanged: (val) => setState(() => _bulkGstOverride = val),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: FilledButton(
                    onPressed: () {
                      final rate = double.tryParse(_bulkRateCtrl.text.trim());
                      if (rate == null || rate < 0 || _selectedTier.isEmpty) return;
                      widget.onBulkUpdateTier(
                        _selectedTier,
                        rate,
                        _bulkGstOverride,
                        _bulkGstOverride == null,
                      );
                    },
                    child: const Text('Apply Tariff to All Rooms in Tier'),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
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
                const Text(
                  'Room Categories & Photos',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Add new room tiers/categories with preview photos, edit tariffs, or remove unused categories.',
                  style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 12),
                ...catalog.roomTiers.map((tier) {
                  final assignedCount =
                      widget.snapshot.rooms.where((r) => r.tier == tier.name).length;
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: _buildPhotoPreview(tier.image),
                    title: Text(tier.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                    subtitle: Text(
                      '${HotelApiService.formatInr(tier.defaultRate)} · ${tier.defaultSqm} m² · Max ${tier.defaultMaxGuests} ($assignedCount rooms)',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit_outlined, size: 19),
                          onPressed: () => _editTierDialog(tier),
                          tooltip: 'Edit category & photo',
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.delete_outline,
                            size: 19,
                            color: assignedCount == 0 ? const Color(0xFFB91C1C) : Colors.grey,
                          ),
                          onPressed: assignedCount == 0
                              ? () {
                                  final nextTiers = catalog.roomTiers
                                      .where((t) => t.name != tier.name)
                                      .map((t) => t.toJson())
                                      .toList();
                                  widget.onUpdateCatalog({'roomTiers': nextTiers});
                                }
                              : null,
                          tooltip: assignedCount == 0 ? 'Remove category' : 'Rooms assigned',
                        ),
                      ],
                    ),
                  );
                }),
                const Divider(height: 20),
                const Text('Add New Room Tier / Category', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: _newTierNameCtrl,
                        decoration: const InputDecoration(
                          isDense: true,
                          labelText: 'Category Name',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _newTierRateCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          isDense: true,
                          labelText: 'Rate ₹',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _newTierSqmCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          isDense: true,
                          labelText: 'Area m²',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _newTierGuestsCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          isDense: true,
                          labelText: 'Max Guests',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _newTierPhotoCtrl,
                        decoration: const InputDecoration(
                          isDense: true,
                          labelText: 'Category Photo URL (optional)',
                          hintText: 'https://...',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.tonal(
                      onPressed: () {
                        final name = _newTierNameCtrl.text.trim();
                        final rate = double.tryParse(_newTierRateCtrl.text.trim()) ?? 7500;
                        final sqm = int.tryParse(_newTierSqmCtrl.text.trim()) ?? 38;
                        final guests = int.tryParse(_newTierGuestsCtrl.text.trim()) ?? 2;
                        final photo = _newTierPhotoCtrl.text.trim();
                        if (name.isEmpty) return;
                        final nextTiers = [
                          ...catalog.roomTiers.map((t) => t.toJson()),
                          {
                            'name': name,
                            'defaultRate': rate.round(),
                            'rackRate': (rate * 1.15).round(),
                            'defaultSqm': sqm,
                            'defaultMaxGuests': guests,
                            if (photo.isNotEmpty) 'image': photo,
                          },
                        ];
                        _newTierNameCtrl.clear();
                        _newTierPhotoCtrl.clear();
                        widget.onUpdateCatalog({'roomTiers': nextTiers});
                      },
                      child: const Text('Add Tier'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Hotel Wings & Wing Photos (Optional)',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Attach wing photos to preview categories, or remove the Hotel Wing option.',
                            style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                          ),
                        ],
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => widget.onUpdateCatalog({'showHotelWing': !catalog.showHotelWing}),
                      icon: Icon(
                        catalog.showHotelWing ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                        size: 16,
                      ),
                      label: Text(catalog.showHotelWing ? 'Remove Wing Option' : 'Enable Wing'),
                    ),
                  ],
                ),
                if (!catalog.showHotelWing) ...[
                  const SizedBox(height: 10),
                  const Text(
                    'Hotel Wing selection is currently hidden across room forms and cards.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                ] else ...[
                  const SizedBox(height: 12),
                  if (catalog.wings.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        'No wings configured. Rooms can be created without wings.',
                        style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                      ),
                    )
                  else
                    ...catalog.wings.map((wing) {
                      final img = catalog.wingPhotos[wing] ?? '';
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: _buildPhotoPreview(img),
                        title: Text(wing, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                        subtitle: Text(
                          img.isEmpty ? 'No wing photo attached' : 'Wing preview photo set',
                          style: const TextStyle(fontSize: 11.5),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.add_a_photo_outlined, size: 19),
                              onPressed: () => _editWingPhotoDialog(wing, img),
                              tooltip: 'Set wing photo',
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, size: 19, color: Color(0xFFB91C1C)),
                              onPressed: () {
                                final nextWings = catalog.wings.where((w) => w != wing).toList();
                                final nextPhotos = Map<String, String>.from(catalog.wingPhotos)
                                  ..remove(wing);
                                widget.onUpdateCatalog({
                                  'wings': nextWings,
                                  'wingPhotos': nextPhotos,
                                });
                              },
                              tooltip: 'Remove wing',
                            ),
                          ],
                        ),
                      );
                    }),
                  const Divider(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _newWingNameCtrl,
                          decoration: const InputDecoration(
                            isDense: true,
                            labelText: 'New Wing Name',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _newWingPhotoCtrl,
                          decoration: const InputDecoration(
                            isDense: true,
                            labelText: 'Wing Photo URL',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.tonal(
                        onPressed: () {
                          final wingName = _newWingNameCtrl.text.trim();
                          if (wingName.isEmpty) return;
                          final nextWings = [
                            ...catalog.wings,
                            if (!catalog.wings.contains(wingName)) wingName,
                          ];
                          final nextPhotos = Map<String, String>.from(catalog.wingPhotos);
                          final photo = _newWingPhotoCtrl.text.trim();
                          if (photo.isNotEmpty) {
                            nextPhotos[wingName] = photo;
                          }
                          _newWingNameCtrl.clear();
                          _newWingPhotoCtrl.clear();
                          widget.onUpdateCatalog({
                            'wings': nextWings,
                            'wingPhotos': nextPhotos,
                            'showHotelWing': true,
                          });
                        },
                        child: const Text('Add Wing'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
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
                const Text(
                  'Dynamic Property Catalog & Options',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Add or remove Attendants, Statuses, KYC IDs, Sources, Payment Methods & SAC categories.',
                  style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _activeCatalogKey,
                  decoration: const InputDecoration(
                    labelText: 'Option List to Customize',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'attendants', child: Text('Housekeeping Attendants')),
                    DropdownMenuItem(value: 'roomStatuses', child: Text('Room Statuses')),
                    DropdownMenuItem(value: 'housekeepingStates', child: Text('Housekeeping States')),
                    DropdownMenuItem(value: 'idTypes', child: Text('KYC ID Types')),
                    DropdownMenuItem(value: 'loyaltyTiers', child: Text('Loyalty Tiers')),
                    DropdownMenuItem(value: 'bookingSources', child: Text('Booking Sources')),
                    DropdownMenuItem(value: 'paymentMethods', child: Text('Payment Methods')),
                  ],
                  onChanged: (val) {
                    if (val != null) setState(() => _activeCatalogKey = val);
                  },
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: currentList
                      .map(
                        (item) => InputChip(
                          label: Text(item, style: const TextStyle(fontSize: 12)),
                          onDeleted: currentList.length > 1
                              ? () {
                                  final next = currentList.where((e) => e != item).toList();
                                  widget.onUpdateCatalog({_activeCatalogKey: next});
                                }
                              : null,
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _newChipCtrl,
                        decoration: const InputDecoration(
                          isDense: true,
                          hintText: 'Add new option...',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () {
                        final txt = _newChipCtrl.text.trim();
                        if (txt.isEmpty) return;
                        final next = [...currentList, if (!currentList.contains(txt)) txt];
                        _newChipCtrl.clear();
                        widget.onUpdateCatalog({_activeCatalogKey: next});
                      },
                      child: const Text('Add'),
                    ),
                  ],
                ),
                const Divider(height: 24),
                const Text('Add Folio Charge Category (SAC)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: _newCatNameCtrl,
                        decoration: const InputDecoration(
                          isDense: true,
                          labelText: 'Category Name',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _newCatSacCtrl,
                        decoration: const InputDecoration(
                          isDense: true,
                          labelText: 'SAC Code',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.tonal(
                      onPressed: () {
                        final name = _newCatNameCtrl.text.trim();
                        if (name.isEmpty) return;
                        final nextCats = [
                          ...catalog.folioCategories.map((c) => c.toJson()),
                          {
                            'name': name,
                            'sacCode': _newCatSacCtrl.text.trim(),
                            'type': 'charge',
                          },
                        ];
                        _newCatNameCtrl.clear();
                        widget.onUpdateCatalog({'folioCategories': nextCats});
                      },
                      child: const Text('Add'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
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
                const Text(
                  'Property GSTIN & Indian GST Tariff Slabs',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Appears on generated Customer Tax Invoices (SAC 996311) and controls automatic CGST/SGST slab rates.',
                  style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Property Legal / Trade Name',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _gstinCtrl,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: '15-Digit Hotel GSTIN',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _addressCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Registered Property Address',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _lowMaxCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: '0% Exempt Max (₹)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _midMaxCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Mid-Slab Max (₹)',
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
                        controller: _midRateCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Mid-Slab GST %',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _highRateCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'High-Slab GST %',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: FilledButton.tonal(
                    onPressed: () {
                      final cfg = GstConfig(
                        lowSlabMaxInr: double.tryParse(_lowMaxCtrl.text.trim()) ?? 1000,
                        midSlabMaxInr: double.tryParse(_midMaxCtrl.text.trim()) ?? 7500,
                        midSlabRatePct: int.tryParse(_midRateCtrl.text.trim()) ?? 12,
                        highSlabRatePct: int.tryParse(_highRateCtrl.text.trim()) ?? 18,
                      );
                      widget.onSavePropertySettings(
                        _nameCtrl.text.trim(),
                        _gstinCtrl.text.trim().toUpperCase(),
                        _addressCtrl.text.trim(),
                        cfg,
                      );
                    },
                    child: const Text('Save Property GSTIN & Slabs'),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Live rule: ≤ ${HotelApiService.formatInr(widget.snapshot.gstConfig.lowSlabMaxInr)} = 0% · ≤ ${HotelApiService.formatInr(widget.snapshot.gstConfig.midSlabMaxInr)} = ${widget.snapshot.gstConfig.midSlabRatePct}% · Above = ${widget.snapshot.gstConfig.highSlabRatePct}%',
                  style: const TextStyle(fontSize: 11.5, color: Color(0xFF475569)),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
