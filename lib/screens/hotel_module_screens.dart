import 'package:flutter/material.dart';

import '../models/hotel_models.dart';
import '../service/hotel_api_service.dart';
import '../widgets/paginated_list_view.dart';

class MaintenanceScreen extends StatefulWidget {
  const MaintenanceScreen({
    required this.api,
    required this.rooms,
    required this.permissions,
    super.key,
  });

  final HotelApiService api;
  final List<HotelRoom> rooms;
  final Set<String> permissions;

  @override
  State<MaintenanceScreen> createState() => _MaintenanceScreenState();
}

class _MaintenanceScreenState extends State<MaintenanceScreen> {
  List<MaintenanceTicket> _tickets = [];
  List<MaintenanceAsset> _assets = [];
  bool _loading = true;
  String? _error;
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  bool get _canManage => widget.permissions.contains('maintenance.manage');

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await Future.wait([
        widget.api.fetchMaintenanceTickets(),
        widget.api.fetchMaintenanceAssets(),
      ]);
      if (!mounted) return;
      setState(() {
        _tickets = result[0] as List<MaintenanceTicket>;
        _assets = result[1] as List<MaintenanceAsset>;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _mutate(Future<void> Function() action, String message) async {
    try {
      await action();
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $error')));
      }
    }
  }

  Future<void> _createTicket() async {
    final title = TextEditingController();
    final description = TextEditingController();
    final roomController = TextEditingController();
    var priority = 'Normal';
    final result = await showDialog<(String, String, String, String?)>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Open maintenance ticket'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: title,
                  decoration: const InputDecoration(labelText: 'Issue'),
                ),
                TextField(
                  controller: description,
                  decoration: const InputDecoration(labelText: 'Details'),
                  minLines: 2,
                  maxLines: 4,
                ),
                TextField(
                  controller: roomController,
                  decoration: const InputDecoration(
                    labelText: 'Room (optional)',
                  ),
                ),
                DropdownButtonFormField<String>(
                  initialValue: priority,
                  decoration: const InputDecoration(labelText: 'Priority'),
                  items: const ['Low', 'Normal', 'High', 'Urgent']
                      .map(
                        (item) =>
                            DropdownMenuItem(value: item, child: Text(item)),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() => priority = value);
                    }
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (title.text.trim().isNotEmpty) {
                  Navigator.pop(context, (
                    title.text.trim(),
                    description.text.trim(),
                    priority,
                    roomController.text.trim().isEmpty
                        ? null
                        : roomController.text.trim(),
                  ));
                }
              },
              child: const Text('Open ticket'),
            ),
          ],
        ),
      ),
    );
    title.dispose();
    description.dispose();
    roomController.dispose();
    if (result != null) {
      await _mutate(
        () => widget.api.createMaintenanceTicket(
          title: result.$1,
          description: result.$2,
          priority: result.$3,
          roomNumber: result.$4,
        ),
        'Maintenance ticket opened',
      );
    }
  }

  Future<void> _createAsset() async {
    final name = TextEditingController();
    final category = TextEditingController(text: 'General');
    final room = TextEditingController();
    final notes = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add asset'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Asset name'),
              ),
              TextField(
                controller: category,
                decoration: const InputDecoration(labelText: 'Category'),
              ),
              TextField(
                controller: room,
                decoration: const InputDecoration(labelText: 'Room (optional)'),
              ),
              TextField(
                controller: notes,
                decoration: const InputDecoration(labelText: 'Notes'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(context, name.text.trim().isNotEmpty),
            child: const Text('Save asset'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _mutate(
        () => widget.api.createMaintenanceAsset(
          name: name.text.trim(),
          category: category.text.trim().isEmpty
              ? 'General'
              : category.text.trim(),
          roomNumber: room.text.trim().isEmpty ? null : room.text.trim(),
          notes: notes.text.trim(),
        ),
        'Asset saved',
      );
    }
    name.dispose();
    category.dispose();
    room.dispose();
    notes.dispose();
  }

  Future<void> _editAsset(MaintenanceAsset asset) async {
    final name = TextEditingController(text: asset.name);
    final category = TextEditingController(text: asset.category);
    final status = TextEditingController(text: asset.status);
    final notes = TextEditingController(text: asset.notes);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Update asset'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Asset name'),
              ),
              TextField(
                controller: category,
                decoration: const InputDecoration(labelText: 'Category'),
              ),
              TextField(
                controller: status,
                decoration: const InputDecoration(labelText: 'Status'),
              ),
              TextField(
                controller: notes,
                decoration: const InputDecoration(labelText: 'Notes'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (name.text.trim().isNotEmpty &&
                  category.text.trim().isNotEmpty &&
                  status.text.trim().isNotEmpty) {
                Navigator.pop(context, true);
              }
            },
            child: const Text('Save changes'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _mutate(
        () => widget.api.updateMaintenanceAsset(
          asset.id,
          name: name.text.trim(),
          category: category.text.trim(),
          status: status.text.trim(),
          notes: notes.text.trim(),
        ),
        'Asset updated',
      );
    }
    name.dispose();
    category.dispose();
    status.dispose();
    notes.dispose();
  }

  Future<void> _assign(MaintenanceTicket ticket) async {
    final assignee = TextEditingController(text: ticket.assignedTo ?? '');
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Assign ticket'),
        content: TextField(
          controller: assignee,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Assigned to'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (assignee.text.trim().isNotEmpty) {
                Navigator.pop(context, assignee.text.trim());
              }
            },
            child: const Text('Assign'),
          ),
        ],
      ),
    );
    assignee.dispose();
    if (value != null) {
      await _mutate(
        () => widget.api.updateMaintenanceTicket(
          ticket.id,
          assignedTo: value,
          status: 'Assigned',
        ),
        'Ticket assigned to $value',
      );
    }
  }

  List<Widget> _ticketsFor(String status) {
    final query = _query.trim().toLowerCase();
    final list = _tickets
        .where((item) => item.status.toLowerCase() == status.toLowerCase())
        .where(
          (item) =>
              query.isEmpty ||
              item.title.toLowerCase().contains(query) ||
              item.description.toLowerCase().contains(query) ||
              item.priority.toLowerCase().contains(query) ||
              (item.roomNumber?.toLowerCase().contains(query) ?? false) ||
              (item.assignedTo?.toLowerCase().contains(query) ?? false),
        )
        .toList();
    if (list.isEmpty) {
      return [const _EmptyMessage('No tickets in this queue.')];
    }
    return list
        .map(
          (ticket) => Card(
            child: ListTile(
              title: Text(ticket.title),
              subtitle: Text(
                '${ticket.priority} · ${ticket.roomNumber == null ? "No room" : "Room ${ticket.roomNumber}"}'
                '${ticket.assignedTo == null ? "" : " · ${ticket.assignedTo}"}\n'
                '${ticket.description}',
              ),
              isThreeLine: ticket.description.isNotEmpty,
              trailing: _canManage
                  ? Wrap(
                      spacing: 4,
                      children: [
                        if (ticket.status != 'Completed')
                          IconButton(
                            tooltip: 'Assign',
                            onPressed: () => _assign(ticket),
                            icon: const Icon(Icons.person_add_alt_1),
                          ),
                        if (ticket.status != 'Completed')
                          IconButton(
                            tooltip: 'Mark completed',
                            onPressed: () => _mutate(
                              () => widget.api.updateMaintenanceTicket(
                                ticket.id,
                                status: 'Completed',
                              ),
                              'Ticket completed',
                            ),
                            icon: const Icon(Icons.task_alt),
                          ),
                      ],
                    )
                  : null,
            ),
          ),
        )
        .toList();
  }

  List<Widget> _assetCards() {
    final query = _query.trim().toLowerCase();
    final assets = _assets
        .where(
          (item) =>
              query.isEmpty ||
              item.name.toLowerCase().contains(query) ||
              item.category.toLowerCase().contains(query) ||
              item.status.toLowerCase().contains(query) ||
              item.notes.toLowerCase().contains(query) ||
              (item.roomNumber?.toLowerCase().contains(query) ?? false),
        )
        .toList();
    if (assets.isEmpty) return [const _EmptyMessage('No assets recorded.')];
    return assets
        .map(
          (asset) => Card(
            child: ListTile(
              leading: const CircleAvatar(
                child: Icon(Icons.precision_manufacturing_outlined),
              ),
              title: Text(asset.name),
              subtitle: Text(
                '${asset.category} · ${asset.roomNumber == null ? "Property asset" : "Room ${asset.roomNumber}"}\n'
                '${asset.status}${asset.notes.isEmpty ? "" : " · ${asset.notes}"}',
              ),
              isThreeLine: asset.notes.isNotEmpty,
              trailing: _canManage
                  ? IconButton(
                      tooltip: 'Edit asset',
                      onPressed: () => _editAsset(asset),
                      icon: const Icon(Icons.edit_outlined),
                    )
                  : null,
            ),
          ),
        )
        .toList();
  }

  Widget _paginatedQueue(List<Widget> children) => PaginatedListView<Widget>(
    items: children,
    padding: const EdgeInsets.all(12),
    separatorBuilder: (_, __) => const SizedBox(height: 8),
    itemBuilder: (_, child) => child,
  );

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return _LoadError(message: _error!, onRetry: _load);
    }
    return DefaultTabController(
      length: 4,
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(
                child: TabBar(
                  isScrollable: true,
                  tabs: [
                    Tab(text: 'Open Tickets'),
                    Tab(text: 'Assigned Tickets'),
                    Tab(text: 'Completed Tickets'),
                    Tab(text: 'Assets'),
                  ],
                ),
              ),
              if (_canManage)
                PopupMenuButton<String>(
                  tooltip: 'Create maintenance record',
                  onSelected: (value) {
                    if (value == 'ticket') _createTicket();
                    if (value == 'asset') _createAsset();
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(value: 'ticket', child: Text('Open ticket')),
                    PopupMenuItem(value: 'asset', child: Text('Add asset')),
                  ],
                ),
              IconButton(
                onPressed: _load,
                tooltip: 'Refresh',
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                hintText: 'Search maintenance tickets or assets',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(Icons.clear),
                      ),
                border: const OutlineInputBorder(),
              ),
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                _paginatedQueue(_ticketsFor('Open')),
                _paginatedQueue(_ticketsFor('Assigned')),
                _paginatedQueue(_ticketsFor('Completed')),
                _paginatedQueue(_assetCards()),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class GuestCrmScreen extends StatefulWidget {
  const GuestCrmScreen({required this.api, required this.canManage, super.key});

  final HotelApiService api;
  final bool canManage;

  @override
  State<GuestCrmScreen> createState() => _GuestCrmScreenState();
}

class _GuestCrmScreenState extends State<GuestCrmScreen> {
  List<GuestCrmRecord> _guests = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await widget.api.fetchGuestCrmRecords();
      if (!mounted) return;
      setState(() {
        _guests = result;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _editPreferences(GuestCrmRecord guest) async {
    final preferences = TextEditingController(
      text: guest.preferences.join(', '),
    );
    final notes = TextEditingController(text: guest.notes);
    final save = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Preferences · ${guest.guestName}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: preferences,
              decoration: const InputDecoration(
                labelText: 'Preferences',
                helperText: 'Separate preferences with commas',
              ),
            ),
            TextField(
              controller: notes,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Guest notes'),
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
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (save == true) {
      try {
        await widget.api.updateGuestProfile(
          guest.id,
          preferences: preferences.text
              .split(',')
              .map((item) => item.trim())
              .where((item) => item.isNotEmpty)
              .toSet()
              .toList(),
          notes: notes.text.trim(),
        );
        await _load();
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Error: $error')));
        }
      }
    }
    preferences.dispose();
    notes.dispose();
  }

  Widget _guestCard(
    GuestCrmRecord guest, {
    String? subtitle,
    Widget? trailing,
  }) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          child: Text(
            guest.guestName.isEmpty ? '?' : guest.guestName[0].toUpperCase(),
          ),
        ),
        title: Text(guest.guestName),
        subtitle: Text(
          subtitle ??
              '${guest.guestEmail.isEmpty ? guest.guestPhone : guest.guestEmail}'
                  ' · ${guest.visits.length} visits',
        ),
        trailing: trailing,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return _LoadError(message: _error!, onRetry: _load);
    }
    return DefaultTabController(
      length: 4,
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(
                child: TabBar(
                  isScrollable: true,
                  tabs: [
                    Tab(text: 'Guest Profile'),
                    Tab(text: 'Visit History'),
                    Tab(text: 'Preferences'),
                    Tab(text: 'Loyalty Summary'),
                  ],
                ),
              ),
              IconButton(
                onPressed: _load,
                tooltip: 'Refresh',
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                PaginatedListView<GuestCrmRecord>(
                  items: _guests,
                  searchHint: 'Search guest, phone, email, or tier',
                  searchPredicate: (guest, query) =>
                      guest.guestName.toLowerCase().contains(query) ||
                      guest.guestPhone.toLowerCase().contains(query) ||
                      guest.guestEmail.toLowerCase().contains(query) ||
                      guest.loyaltyTier.toLowerCase().contains(query),
                  padding: const EdgeInsets.all(12),
                  itemBuilder: (context, guest) => _guestCard(
                    guest,
                    subtitle:
                        '${guest.guestPhone} · ${guest.guestEmail}\n'
                        '${guest.loyaltyTier} · ${guest.visits.length} visits',
                  ),
                ),
                PaginatedListView<GuestCrmRecord>(
                  items: _guests,
                  searchHint: 'Search guest or confirmation',
                  searchPredicate: (guest, query) =>
                      guest.guestName.toLowerCase().contains(query) ||
                      guest.visits.any(
                        (visit) => visit.confirmationCode
                            .toLowerCase()
                            .contains(query),
                      ),
                  padding: const EdgeInsets.all(12),
                  itemBuilder: (context, guest) => Column(
                    children: [
                      for (final visit in guest.visits)
                        Card(
                          child: ListTile(
                            leading: const Icon(Icons.history),
                            title: Text(guest.guestName),
                            subtitle: Text(
                              '${visit.confirmationCode} · ${visit.checkInDate} to ${visit.checkOutDate}'
                              ' · ${visit.stage}',
                            ),
                            trailing: Text(
                              visit.roomNumber == null
                                  ? visit.roomTier
                                  : 'Room ${visit.roomNumber}',
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                PaginatedListView<GuestCrmRecord>(
                  items: _guests,
                  searchHint: 'Search guest or preference',
                  searchPredicate: (guest, query) =>
                      guest.guestName.toLowerCase().contains(query) ||
                      guest.preferences.any(
                        (preference) =>
                            preference.toLowerCase().contains(query),
                      ),
                  padding: const EdgeInsets.all(12),
                  itemBuilder: (context, guest) => _guestCard(
                    guest,
                    subtitle: guest.preferences.isEmpty
                        ? 'No preferences recorded'
                        : guest.preferences.join(' · '),
                    trailing: widget.canManage
                        ? IconButton(
                            tooltip: 'Edit preferences',
                            onPressed: () => _editPreferences(guest),
                            icon: const Icon(Icons.edit_outlined),
                          )
                        : null,
                  ),
                ),
                PaginatedListView<GuestCrmRecord>(
                  items: _guests,
                  searchHint: 'Search guest or loyalty tier',
                  searchPredicate: (guest, query) =>
                      guest.guestName.toLowerCase().contains(query) ||
                      guest.loyaltyTier.toLowerCase().contains(query),
                  padding: const EdgeInsets.all(12),
                  itemBuilder: (context, guest) => Card(
                    child: ListTile(
                      leading: const Icon(Icons.stars_outlined),
                      title: Text(guest.guestName),
                      subtitle: Text(
                        '${guest.loyaltyTier} · ${guest.totalNights} nights stayed',
                      ),
                      trailing: Text(
                        HotelApiService.formatInr(guest.totalSpendInr),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class AuditLogScreen extends StatefulWidget {
  const AuditLogScreen({required this.api, super.key});

  final HotelApiService api;

  @override
  State<AuditLogScreen> createState() => _AuditLogScreenState();
}

class _AuditLogScreenState extends State<AuditLogScreen> {
  List<AuditLogEntry> _entries = [];
  bool _loading = true;
  String? _error;
  String _filter = 'All';

  static const _categories = [
    'All',
    'Room Updates',
    'Rate Changes',
    'Booking Changes',
    'Payment Actions',
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final entries = await widget.api.fetchAuditLog();
      if (!mounted) return;
      setState(() {
        _entries = entries;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) return _LoadError(message: _error!, onRetry: _load);
    final entries = _filter == 'All'
        ? _entries
        : _entries.where((entry) => entry.category == _filter).toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _filter,
                  decoration: const InputDecoration(labelText: 'Track'),
                  items: _categories
                      .map(
                        (item) =>
                            DropdownMenuItem(value: item, child: Text(item)),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => _filter = value);
                  },
                ),
              ),
              IconButton(
                onPressed: _load,
                tooltip: 'Refresh',
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
        ),
        Expanded(
          child: PaginatedListView<AuditLogEntry>(
            items: entries,
            searchHint: 'Search audit action, actor, or summary',
            emptyMessage: 'No audit events for this category.',
            searchPredicate: (entry, query) =>
                entry.action.toLowerCase().contains(query) ||
                entry.actor.toLowerCase().contains(query) ||
                entry.summary.toLowerCase().contains(query),
            padding: const EdgeInsets.all(12),
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, entry) {
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.history),
                  title: Text(entry.action),
                  subtitle: Text(
                    '${entry.category} · ${entry.actor}\n'
                    '${entry.summary}\n${entry.timestamp}',
                  ),
                  isThreeLine: true,
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class NightAuditScreen extends StatefulWidget {
  const NightAuditScreen({
    required this.api,
    required this.snapshot,
    super.key,
  });

  final HotelApiService api;
  final PropertySnapshot snapshot;

  @override
  State<NightAuditScreen> createState() => _NightAuditScreenState();
}

class _NightAuditScreenState extends State<NightAuditScreen> {
  List<NightAuditRecord> _history = [];
  bool _loading = true;
  bool _running = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final history = await widget.api.fetchNightAudits();
      if (!mounted) return;
      setState(() {
        _history = history;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _runAudit() async {
    setState(() => _running = true);
    try {
      await widget.api.runNightAudit();
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Night audit completed')));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unable to run night audit: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  String _today() {
    final now = DateTime.now();
    return '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
  }

  Widget _recordTile(NightAuditRecord record) => Card(
    child: ListTile(
      leading: const Icon(Icons.fact_check_outlined),
      title: Text('Business date ${record.businessDate}'),
      subtitle: Text(
        'Run by ${record.runBy} · ${record.runAt}\n'
        '${record.arrivals} arrivals · ${record.departures} departures · '
        '${record.inHouseGuests} in-house · ${record.dirtyRooms} dirty rooms\n'
        'Outstanding ${HotelApiService.formatInr(record.outstandingBalanceInr)}',
      ),
      isThreeLine: true,
    ),
  );

  List<GuestReservation> _reservationsFor(
    String date, {
    required bool arrival,
  }) => widget.snapshot.reservations.where((reservation) {
    final target = arrival ? reservation.checkInDate : reservation.checkOutDate;
    return target.startsWith(date) &&
        !reservation.stage.toLowerCase().contains('checked-out');
  }).toList();

  Widget _reservationList(List<GuestReservation> reservations, String empty) {
    if (reservations.isEmpty) return _EmptyMessage(empty);
    return ListView(
      padding: const EdgeInsets.all(12),
      children: reservations
          .map(
            (reservation) => Card(
              child: ListTile(
                leading: const Icon(Icons.person_outline),
                title: Text(reservation.guestName),
                subtitle: Text(
                  '${reservation.confirmationCode} · ${reservation.stage}',
                ),
                trailing: Text(
                  reservation.roomNumber == null
                      ? reservation.roomTier
                      : 'Room ${reservation.roomNumber}',
                ),
              ),
            ),
          )
          .toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) return _LoadError(message: _error!, onRetry: _load);
    final arrivals = _reservationsFor(_today(), arrival: true);
    final departures = _reservationsFor(_today(), arrival: false);
    final inHouse = widget.snapshot.reservations
        .where((reservation) => reservation.stage.toLowerCase() == 'checked-in')
        .toList();
    final balances = inHouse.map((reservation) {
      final balance = widget.snapshot.folioItems
          .where((item) => item.reservationId == reservation.id)
          .fold<double>(0, (total, item) => total + item.amount);
      return (reservation, balance);
    }).toList();
    return DefaultTabController(
      length: 6,
      child: Column(
        children: [
          Row(
            children: [
              const Spacer(),
              FilledButton.icon(
                onPressed: _running ? null : _runAudit,
                icon: _running
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.play_arrow),
                label: const Text('Run Audit'),
              ),
              IconButton(
                onPressed: _load,
                tooltip: 'Refresh',
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Arrivals'),
              Tab(text: 'Departures'),
              Tab(text: 'Folio Review'),
              Tab(text: 'Room Status'),
              Tab(text: 'Run Audit'),
              Tab(text: 'Audit Report'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                _reservationList(arrivals, 'No arrivals for today.'),
                _reservationList(departures, 'No departures for today.'),
                ListView(
                  padding: const EdgeInsets.all(12),
                  children: balances
                      .map(
                        (entry) => Card(
                          child: ListTile(
                            title: Text(entry.$1.guestName),
                            subtitle: Text(
                              'Room ${entry.$1.roomNumber ?? "-"}',
                            ),
                            trailing: Text(
                              HotelApiService.formatInr(
                                entry.$2 > 0 ? entry.$2 : 0,
                              ),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
                GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 170,
                    mainAxisExtent: 92,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                  ),
                  itemCount: widget.snapshot.rooms.length,
                  itemBuilder: (context, index) {
                    final room = widget.snapshot.rooms[index];
                    return Card(
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              room.number,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text('${room.status} · ${room.housekeeping}'),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                _history.isEmpty
                    ? const _EmptyMessage('No night audit has been run yet.')
                    : ListView(
                        padding: const EdgeInsets.all(12),
                        children: [_recordTile(_history.first)],
                      ),
                _history.isEmpty
                    ? const _EmptyMessage('No audit reports available.')
                    : ListView(
                        padding: const EdgeInsets.all(12),
                        children: _history.map(_recordTile).toList(),
                      ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class HotelAdministrationScreen extends StatefulWidget {
  const HotelAdministrationScreen({required this.api, super.key});

  final HotelApiService api;

  @override
  State<HotelAdministrationScreen> createState() =>
      _HotelAdministrationScreenState();
}

class _HotelAdministrationScreenState extends State<HotelAdministrationScreen> {
  List<UserSummary> _users = [];
  List<RoleDefinition> _roles = [];
  List<PermissionDefinition> _permissions = [];
  bool _loading = true;
  String? _error;

  static const _assignableRoles = [
    'ADMIN',
    'MANAGER',
    'RECEPTION',
    'HOUSEKEEPING',
    'ACCOUNTANT',
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        widget.api.fetchUsers(),
        widget.api.fetchRoleDefinitions(),
        widget.api.fetchPermissionDefinitions(),
      ]);
      if (!mounted) return;
      setState(() {
        _users = results[0] as List<UserSummary>;
        _roles = results[1] as List<RoleDefinition>;
        _permissions = results[2] as List<PermissionDefinition>;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _createUser() async {
    final username = TextEditingController();
    final password = TextEditingController();
    var role = 'RECEPTION';
    final request = await showDialog<(String, String, String)>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Create user'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: username,
                decoration: const InputDecoration(labelText: 'Username'),
              ),
              TextField(
                controller: password,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Temporary password',
                ),
              ),
              DropdownButtonFormField<String>(
                initialValue: role,
                decoration: const InputDecoration(labelText: 'Role'),
                items: _assignableRoles
                    .map(
                      (item) =>
                          DropdownMenuItem(value: item, child: Text(item)),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setDialogState(() => role = value);
                },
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
                if (username.text.trim().isNotEmpty &&
                    password.text.isNotEmpty) {
                  Navigator.pop(context, (
                    username.text.trim(),
                    password.text,
                    role,
                  ));
                }
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
    if (request != null) {
      try {
        await widget.api.createUser(
          username: request.$1,
          password: request.$2,
          role: request.$3,
        );
        await _load();
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Unable to create user: $error')),
          );
        }
      }
    }
    username.dispose();
    password.dispose();
  }

  Future<void> _updateRole(UserSummary user, String role) async {
    try {
      await widget.api.updateUserRole(user.id, role);
      await _load();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unable to update role: $error')),
        );
      }
    }
  }

  Future<void> _updateStatus(UserSummary user, bool enabled) async {
    try {
      await widget.api.updateUserStatus(user.id, enabled);
      await _load();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unable to update user: $error')),
        );
      }
    }
  }

  Future<void> _savePermissions(RoleDefinition role) async {
    if (role.name.toUpperCase() == 'ADMIN') return;
    final selected = role.permissions.toSet();
    final updated = await showDialog<List<String>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('${role.name} permissions'),
          content: SizedBox(
            width: 520,
            child: ListView(
              shrinkWrap: true,
              children: _permissions
                  .map(
                    (permission) => CheckboxListTile(
                      value: selected.contains(permission.key),
                      title: Text(permission.label),
                      subtitle: Text(permission.description),
                      onChanged: (checked) {
                        setDialogState(() {
                          if (checked == true) {
                            selected.add(permission.key);
                          } else {
                            selected.remove(permission.key);
                          }
                        });
                      },
                    ),
                  )
                  .toList(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, selected.toList()),
              child: const Text('Save permissions'),
            ),
          ],
        ),
      ),
    );
    if (updated != null) {
      try {
        await widget.api.updateRolePermissions(role.name, updated);
        await _load();
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Unable to save permissions: $error')),
          );
        }
      }
    }
  }

  Widget _usersTab() => Column(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
        child: Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            onPressed: _createUser,
            icon: const Icon(Icons.person_add_alt_1),
            label: const Text('Add user'),
          ),
        ),
      ),
      Expanded(
        child: PaginatedListView<UserSummary>(
          items: _users,
          searchHint: 'Search username or role',
          searchPredicate: (user, query) =>
              user.username.toLowerCase().contains(query) ||
              user.role.toLowerCase().contains(query),
          padding: const EdgeInsets.all(12),
          itemBuilder: (context, user) => Card(
            child: ListTile(
              title: Text(user.username),
              subtitle: Text(user.enabled ? 'Enabled' : 'Disabled'),
              leading: const Icon(Icons.account_circle_outlined),
              trailing: Wrap(
                spacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  DropdownButton<String>(
                    value: _assignableRoles.contains(user.role.toUpperCase())
                        ? user.role.toUpperCase()
                        : 'MANAGER',
                    items: _assignableRoles
                        .map(
                          (role) =>
                              DropdownMenuItem(value: role, child: Text(role)),
                        )
                        .toList(),
                    onChanged: (role) {
                      if (role != null && role != user.role) {
                        _updateRole(user, role);
                      }
                    },
                  ),
                  Switch(
                    value: user.enabled,
                    onChanged: (enabled) => _updateStatus(user, enabled),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ],
  );

  Widget _rolesTab() => PaginatedListView<RoleDefinition>(
    items: _roles,
    searchHint: 'Search role',
    searchPredicate: (role, query) => role.name.toLowerCase().contains(query),
    padding: const EdgeInsets.all(12),
    itemBuilder: (context, role) => Card(
      child: ListTile(
        leading: const Icon(Icons.badge_outlined),
        title: Text(role.name),
        subtitle: Text('${role.permissions.length} permissions'),
        trailing: role.name.toUpperCase() == 'ADMIN'
            ? const Text('Full access')
            : IconButton(
                tooltip: 'Edit permissions',
                onPressed: () => _savePermissions(role),
                icon: const Icon(Icons.tune),
              ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) return _LoadError(message: _error!, onRetry: _load);
    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(
                child: TabBar(
                  isScrollable: true,
                  tabs: [
                    Tab(text: 'Users'),
                    Tab(text: 'Roles'),
                    Tab(text: 'Permissions'),
                  ],
                ),
              ),
              IconButton(
                onPressed: _load,
                tooltip: 'Refresh',
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                _usersTab(),
                _rolesTab(),
                PaginatedListView<PermissionDefinition>(
                  items: _permissions,
                  searchHint: 'Search permission',
                  searchPredicate: (permission, query) =>
                      permission.label.toLowerCase().contains(query) ||
                      permission.description.toLowerCase().contains(query) ||
                      permission.key.toLowerCase().contains(query),
                  padding: const EdgeInsets.all(12),
                  itemBuilder: (context, permission) => Card(
                    child: ListTile(
                      leading: const Icon(Icons.verified_user_outlined),
                      title: Text(permission.label),
                      subtitle: Text(
                        '${permission.description}\n${permission.key}',
                      ),
                      isThreeLine: true,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyMessage extends StatelessWidget {
  const _EmptyMessage(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(message, textAlign: TextAlign.center),
    ),
  );
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(message, textAlign: TextAlign.center),
        const SizedBox(height: 12),
        FilledButton(onPressed: onRetry, child: const Text('Retry')),
      ],
    ),
  );
}
