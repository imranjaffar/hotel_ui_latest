import 'package:flutter/material.dart';

import '../models/hotel_models.dart';
import '../widgets/paginated_list_view.dart';

class HousekeepingBoardScreen extends StatefulWidget {
  final List<HotelRoom> rooms;
  final PropertyCatalog catalog;
  final Future<void> Function(String roomNumber, String nextStatus)
  onUpdateStatus;
  final Future<void> Function(String roomNumber, String attendant) onAssignTask;

  const HousekeepingBoardScreen({
    super.key,
    required this.rooms,
    required this.catalog,
    required this.onUpdateStatus,
    required this.onAssignTask,
  });

  @override
  State<HousekeepingBoardScreen> createState() =>
      _HousekeepingBoardScreenState();
}

class _HousekeepingBoardScreenState extends State<HousekeepingBoardScreen> {
  static const _links = [
    'My Tasks',
    'Assign Tasks',
    'Cleaning Queue',
    'Ready to Inspect',
    'Inspected Rooms',
  ];

  int _selectedLink = 0;
  String? _selectedAttendant;

  String _status(HotelRoom room) => room.housekeeping.trim().toLowerCase();

  List<HotelRoom> _roomsForLink() {
    switch (_links[_selectedLink]) {
      case 'My Tasks':
        return widget.rooms.where((room) {
          final mine =
              _selectedAttendant == null ||
              _selectedAttendant == room.assignedAttendant;
          return mine &&
              ['dirty', 'in progress', 'clean'].contains(_status(room));
        }).toList();
      case 'Assign Tasks':
      case 'Cleaning Queue':
        return widget.rooms
            .where(
              (room) =>
                  _status(room) == 'dirty' ||
                  room.status.toLowerCase().contains('turnover'),
            )
            .toList();
      case 'Ready to Inspect':
        return widget.rooms.where((room) => _status(room) == 'clean').toList();
      case 'Inspected Rooms':
        return widget.rooms
            .where((room) => _status(room) == 'inspected')
            .toList();
      default:
        return const [];
    }
  }

  Future<void> _assign(HotelRoom room) async {
    final attendants = widget.catalog.attendants;
    if (attendants.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No housekeeping attendants configured.')),
      );
      return;
    }
    var selected = attendants.contains(room.assignedAttendant)
        ? room.assignedAttendant
        : attendants.first;
    final attendant = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Assign room ${room.number}'),
          content: DropdownButtonFormField<String>(
            initialValue: selected,
            decoration: const InputDecoration(labelText: 'Attendant'),
            items: attendants
                .map((name) => DropdownMenuItem(value: name, child: Text(name)))
                .toList(),
            onChanged: (value) {
              if (value != null) setDialogState(() => selected = value);
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, selected),
              child: const Text('Assign'),
            ),
          ],
        ),
      ),
    );
    if (attendant != null) {
      await widget.onAssignTask(room.number, attendant);
    }
  }

  Future<void> _advance(HotelRoom room) async {
    final current = _status(room);
    final next = current == 'dirty'
        ? _catalogState('In Progress')
        : current == 'in progress'
        ? _catalogState('Clean')
        : current == 'clean'
        ? _catalogState('Inspected')
        : _catalogState('Dirty');
    await widget.onUpdateStatus(room.number, next);
  }

  String _catalogState(String preferred) {
    for (final state in widget.catalog.housekeepingStates) {
      if (state.toLowerCase() == preferred.toLowerCase()) return state;
    }
    return preferred;
  }

  @override
  Widget build(BuildContext context) {
    final rooms = _roomsForLink()..sort((a, b) => a.number.compareTo(b.number));
    final attendants = widget.catalog.attendants;
    _selectedAttendant ??= attendants.isEmpty ? null : attendants.first;

    return Column(
      children: [
        SizedBox(
          height: 58,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            itemCount: _links.length,
            itemBuilder: (context, index) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: ChoiceChip(
                label: Text(_links[index]),
                selected: _selectedLink == index,
                onSelected: (_) => setState(() => _selectedLink = index),
              ),
            ),
          ),
        ),
        if (_links[_selectedLink] == 'My Tasks' && attendants.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: DropdownButtonFormField<String>(
              initialValue: _selectedAttendant,
              decoration: const InputDecoration(
                labelText: 'Attendant',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: attendants
                  .map(
                    (name) => DropdownMenuItem(value: name, child: Text(name)),
                  )
                  .toList(),
              onChanged: (value) => setState(() => _selectedAttendant = value),
            ),
          ),
        Expanded(
          child: PaginatedListView<HotelRoom>(
            items: rooms,
            searchHint: 'Search room number or tier',
            emptyMessage: _selectedLink == 'Inspected Rooms'
                ? 'No inspected rooms.'
                : 'No rooms in this queue.',
            searchPredicate: (room, query) =>
                room.number.toLowerCase().contains(query) ||
                room.tier.toLowerCase().contains(query),
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, room) {
              final canAssign = _selectedLink == 1 || _selectedLink == 2;
              final canAdvance = _selectedLink != 4;
              return Card(
                elevation: 0,
                child: ListTile(
                  leading: CircleAvatar(child: Text(room.number)),
                  title: Text('Room ${room.number} · ${room.tier}'),
                  subtitle: Text(
                    '${room.housekeeping} · ${room.assignedAttendant}',
                  ),
                  trailing: Wrap(
                    spacing: 4,
                    children: [
                      if (canAssign)
                        IconButton(
                          tooltip: 'Assign task',
                          onPressed: () => _assign(room),
                          icon: const Icon(Icons.person_add_alt_1),
                        ),
                      if (canAdvance)
                        IconButton(
                          tooltip: 'Advance housekeeping status',
                          onPressed: () => _advance(room),
                          icon: const Icon(Icons.arrow_forward),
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
