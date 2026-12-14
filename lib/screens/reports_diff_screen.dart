import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/hotel_models.dart';
import '../service/hotel_api_service.dart';
import '../service/pdf_export_service.dart';
import 'customer_bill_sheet.dart';

class ReportsDiffScreen extends StatefulWidget {
  final PropertySnapshot snapshot;
  final ShiftDiffReport? diffReport;
  final HotelApiService api;
  final Future<void> Function(String? label) onCaptureBaseline;

  const ReportsDiffScreen({
    super.key,
    required this.snapshot,
    required this.diffReport,
    required this.api,
    required this.onCaptureBaseline,
  });

  @override
  State<ReportsDiffScreen> createState() => _ReportsDiffScreenState();
}

class _ReportsDiffScreenState extends State<ReportsDiffScreen> {
  int _sectionIndex = 0;
  final TextEditingController _baselineLabelCtrl = TextEditingController();
  String? _selectedReservationId;
  CustomerBill? _selectedBill;
  bool _loadingBill = false;

  @override
  void initState() {
    super.initState();
    if (widget.snapshot.reservations.isNotEmpty) {
      _selectedReservationId = widget.snapshot.reservations.first.id;
      _loadBill(_selectedReservationId!);
    }
  }

  @override
  void didUpdateWidget(covariant ReportsDiffScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_selectedReservationId != null &&
        oldWidget.snapshot.folioItems.length !=
            widget.snapshot.folioItems.length) {
      _loadBill(_selectedReservationId!);
    }
  }

  @override
  void dispose() {
    _baselineLabelCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadBill(String reservationId) async {
    setState(() => _loadingBill = true);
    try {
      final bill = await widget.api.fetchCustomerBill(reservationId);
      if (mounted) {
        setState(() {
          _selectedBill = bill;
          _loadingBill = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingBill = false);
    }
  }

  Future<void> _copyShiftDiffSummary(ShiftDiffReport report) async {
    final buf = StringBuffer()
      ..writeln('SHIFT DIFF REPORT — ${widget.snapshot.propertyName}')
      ..writeln(
        'Baseline: ${report.baselineLabel} (${report.baselineCapturedAt})',
      )
      ..writeln('Occupied Room Delta: ${report.deltaOccupiedRooms}')
      ..writeln(
        'Gross Billed Delta: ${HotelApiService.formatInr(report.deltaGrossBilledInr)}',
      )
      ..writeln(
        'Collections Delta: ${HotelApiService.formatInr(report.deltaCollectedInr)}',
      )
      ..writeln(
        'Open Balance Delta: ${HotelApiService.formatInr(report.deltaOpenBalanceInr)}',
      )
      ..writeln('\nRoom Diffs: ${report.roomDiffs.length}');
    for (final r in report.roomDiffs) {
      buf.writeln(
        '- Room ${r.roomNumber} (${r.tier}): ${r.changes.join(", ")}',
      );
    }

    buf.writeln('\nReservation Diffs: ${report.reservationDiffs.length}');
    for (final res in report.reservationDiffs) {
      buf.writeln(
        '- ${res.confirmationCode} ${res.guestName} [${res.changeType}]: ${res.summary}',
      );
    }
    buf.writeln('\nFolio Diffs: ${report.folioDiffs.length}');
    for (final f in report.folioDiffs) {
      buf.writeln(
        '- ${f.guest} · ${f.description}: ${HotelApiService.formatInr(f.amountInr)}',
      );
    }

    await Clipboard.setData(ClipboardData(text: buf.toString()));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Shift diff report copied to clipboard')),
      );
    }
  }

  Future<void> _exportAllReports() async {
    try {
      var bill = _selectedBill;
      if (bill == null && _selectedReservationId != null) {
        bill = await widget.api.fetchCustomerBill(_selectedReservationId!);
      }
      final shared = await PdfExportService.shareAllReports(
        snapshot: widget.snapshot,
        diffReport: widget.diffReport,
        customerBill: bill,
      );
      if (mounted && !shared) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('PDF sharing was not available.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unable to export reports: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            children: [
              SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 0, label: Text('Shift Diff')),
                  ButtonSegment(value: 1, label: Text('GST & Audit')),
                  ButtonSegment(value: 2, label: Text('Customer Bill')),
                ],
                selected: {_sectionIndex},
                onSelectionChanged: (s) =>
                    setState(() => _sectionIndex = s.first),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _exportAllReports,
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: const Text('Export All Reports PDF'),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _sectionIndex == 0
              ? _buildShiftDiffTab()
              : _sectionIndex == 1
              ? _buildGstAuditTab()
              : _buildCustomerBillTab(),
        ),
      ],
    );
  }

  Widget _buildShiftDiffTab() {
    final report = widget.diffReport;
    if (report == null) {
      return const Center(child: Text('No diff report loaded yet.'));
    }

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
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Baseline: ${report.baselineLabel}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _baselineLabelCtrl,
                        decoration: const InputDecoration(
                          isDense: true,
                          hintText: 'e.g. Evening Shift Handover',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () {
                        final label = _baselineLabelCtrl.text.trim();
                        _baselineLabelCtrl.clear();
                        widget.onCaptureBaseline(label.isEmpty ? null : label);
                      },
                      child: const Text('Capture'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _deltaBox(
              'Occupied Δ',
              '${report.deltaOccupiedRooms >= 0 ? "+" : ""}${report.deltaOccupiedRooms}',
            ),
            const SizedBox(width: 8),
            _deltaBox(
              'Gross Billed Δ',
              HotelApiService.formatInr(report.deltaGrossBilledInr),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            _deltaBox(
              'Collected Δ',
              HotelApiService.formatInr(report.deltaCollectedInr),
            ),
            const SizedBox(width: 8),
            _deltaBox(
              'Balance Δ',
              HotelApiService.formatInr(report.deltaOpenBalanceInr),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => _copyShiftDiffSummary(report),
            icon: const Icon(Icons.copy_outlined, size: 18),
            label: const Text('Copy Shift Diff Report'),
          ),
        ),
        const SizedBox(height: 14),
        _sectionHeader('Room & Tariff Diffs (${report.roomDiffs.length})'),
        if (report.roomDiffs.isEmpty)
          const _EmptyHint(
            'No room status, housekeeping, or tariff changes since baseline.',
          )
        else
          ...report.roomDiffs.map(
            (r) => Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              child: ListTile(
                title: Text(
                  'Room ${r.roomNumber} · ${r.tier}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  r.changes.join('\n'),
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ),
          ),
        const SizedBox(height: 10),
        _sectionHeader(
          'Reservation Movement (${report.reservationDiffs.length})',
        ),
        if (report.reservationDiffs.isEmpty)
          const _EmptyHint('No booking or check-in transitions since baseline.')
        else
          ...report.reservationDiffs.map(
            (res) => Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              child: ListTile(
                title: Text(
                  '${res.guestName} (${res.confirmationCode})',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  '${res.changeType} · ${res.summary}',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ),
          ),
        const SizedBox(height: 10),
        _sectionHeader('New Folio Postings (${report.folioDiffs.length})'),
        if (report.folioDiffs.isEmpty)
          const _EmptyHint(
            'No new charges, GST postings, or UPI settlements since baseline.',
          )
        else
          ...report.folioDiffs.map(
            (f) => Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              child: ListTile(
                title: Text(
                  f.description,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                  ),
                ),
                subtitle: Text(
                  '${f.guest} · ${f.category}',
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: Text(
                  HotelApiService.formatInr(f.amountInr),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildGstAuditTab() {
    final charges = widget.snapshot.folioItems
        .where((f) => f.amount > 0)
        .toList();
    final payments = widget.snapshot.folioItems
        .where((f) => f.amount < 0)
        .toList();
    final totalGst = charges
        .where((c) => c.category.toUpperCase().contains('GST'))
        .fold<double>(0, (s, c) => s + c.amount);
    final totalGross = charges.fold<double>(0, (s, c) => s + c.amount);
    final totalCollected = payments.fold<double>(
      0,
      (s, c) => s + c.amount.abs(),
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            _deltaBox('Gross Revenue', HotelApiService.formatInr(totalGross)),
            const SizedBox(width: 8),
            _deltaBox(
              'Total GST (996311)',
              HotelApiService.formatInr(totalGst),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            _deltaBox(
              'CGST / SGST Split',
              '${HotelApiService.formatInr(totalGst / 2)} each',
            ),
            const SizedBox(width: 8),
            _deltaBox(
              'UPI / Collected',
              HotelApiService.formatInr(totalCollected),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _sectionHeader('Room Rate & Effective GST Schedule'),
        ...widget.snapshot.rooms.map((r) {
          final pct = HotelApiService.getGstSlabPercent(
            r.nightlyRate,
            config: widget.snapshot.gstConfig,
            overridePct: r.gstRateOverridePct,
          );
          return Card(
            elevation: 0,
            margin: const EdgeInsets.only(bottom: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            child: ListTile(
              title: Text(
                'Room ${r.number} · ${formatBillTier(r.tier)}',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              subtitle: Text(
                '${widget.snapshot.catalog.showHotelWing && r.wing.trim().isNotEmpty ? "${r.wing} · " : ""}${r.gstRateOverridePct != null ? "Manual Override" : "Auto Slab"}',
                style: const TextStyle(fontSize: 12),
              ),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    HotelApiService.formatInr(r.nightlyRate),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    '$pct% GST',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF0F766E),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildCustomerBillTab() {
    final reservations = widget.snapshot.reservations;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        DropdownButtonFormField<String>(
          value: _selectedReservationId,
          decoration: const InputDecoration(
            labelText: 'Select Guest Booking for Tax Invoice',
            border: OutlineInputBorder(),
          ),
          items: reservations
              .map(
                (r) => DropdownMenuItem<String>(
                  value: r.id,
                  child: Text(
                    '${r.guestName} · Room ${r.roomNumber ?? "Pending"} (${r.confirmationCode})',
                  ),
                ),
              )
              .toList(),
          onChanged: (val) {
            if (val == null) return;
            setState(() => _selectedReservationId = val);
            _loadBill(val);
          },
        ),
        const SizedBox(height: 14),
        if (_loadingBill)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(),
            ),
          )
        else if (_selectedBill != null)
          CustomerBillWidget(bill: _selectedBill!)
        else
          const _EmptyHint(
            'Select a reservation to view or copy the GST Tax Invoice.',
          ),
      ],
    );
  }

  Widget _deltaBox(String title, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: Color(0xFF0F172A),
        ),
      ),
    );
  }
}

class _EmptyHint extends StatelessWidget {
  final String text;
  const _EmptyHint(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
      ),
    );
  }
}
