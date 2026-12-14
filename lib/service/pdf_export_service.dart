import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/hotel_models.dart';
import 'hotel_api_service.dart';

class PdfExportService {
  static Future<void> printCustomerBill(CustomerBill bill) async {
    await Printing.layoutPdf(
      name: 'Tax Invoice ${bill.invoiceNumber}',
      onLayout: (_) => generateCustomerBill(bill),
    );
  }

  static Future<bool> shareCustomerBill(CustomerBill bill) async {
    final bytes = await generateCustomerBill(bill);
    return Printing.sharePdf(
      bytes: bytes,
      filename: _safeFilename('Tax Invoice ${bill.invoiceNumber}'),
      subject: 'Tax Invoice ${bill.invoiceNumber}',
      body: 'Tax invoice for ${bill.reservation.guestName}',
    );
  }

  static Future<bool> shareAllReports({
    required PropertySnapshot snapshot,
    required ShiftDiffReport? diffReport,
    required CustomerBill? customerBill,
  }) async {
    final bytes = await generateAllReports(
      snapshot: snapshot,
      diffReport: diffReport,
      customerBill: customerBill,
    );
    return Printing.sharePdf(
      bytes: bytes,
      filename: _safeFilename('${snapshot.propertyName} Reports'),
      subject: 'Hotel reports',
      body: 'Shift diff, GST audit, and customer bill reports',
    );
  }

  static Future<Uint8List> generateCustomerBill(CustomerBill bill) async {
    final document = pw.Document();
    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (_) => [
          pw.Text(
            'TAX INVOICE',
            style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          pw.Text(
            bill.propertyName,
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          pw.Text(bill.propertyAddress),
          pw.Text('GSTIN: ${bill.propertyGstin}'),
          pw.Divider(),
          _kv('Invoice Number', bill.invoiceNumber),
          _kv('Bill Date', bill.billDate),
          _kv('Guest', bill.reservation.guestName),
          _kv('Booking / PNR', bill.reservation.confirmationCode),
          _kv(
            'Room & Stay',
            'Room ${bill.reservation.roomNumber ?? "-"} · '
                '${_tier(bill.reservation.roomTier)} · '
                '${bill.reservation.nights} nights',
          ),
          _kv(
            'Check-in / Out',
            '${bill.reservation.checkInDate} to ${bill.reservation.checkOutDate}',
          ),
          if (bill.reservation.companyGstin != null &&
              bill.reservation.companyGstin!.isNotEmpty)
            _kv('Buyer GSTIN', bill.reservation.companyGstin!),
          pw.SizedBox(height: 16),
          pw.Text(
            'Itemized Folio Charges',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: const ['Description', 'SAC', 'Qty', 'Amount'],
            data: bill.charges
                .map(
                  (item) => [
                    item.description,
                    item.sacCode ?? '996311',
                    item.quantity,
                    _inr(item.amount),
                  ],
                )
                .toList(),
          ),
          if (bill.payments.isNotEmpty) ...[
            pw.SizedBox(height: 16),
            pw.Text(
              'Payments Received',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 6),
            pw.TableHelper.fromTextArray(
              headers: const ['Description', 'Method', 'Amount'],
              data: bill.payments
                  .map(
                    (item) => [
                      item.description,
                      item.paymentMethod ?? 'UPI',
                      _inr(item.amount.abs()),
                    ],
                  )
                  .toList(),
            ),
          ],
          pw.SizedBox(height: 16),
          _kv('Taxable Value', _inr(bill.taxableSubtotalInr)),
          _kv('CGST', _inr(bill.cgstInr)),
          _kv('SGST', _inr(bill.sgstInr)),
          _kv('Gross Invoice Total', _inr(bill.grossTotalInr), bold: true),
          _kv('Total Paid', _inr(bill.paidTotalInr)),
          _kv('Balance Payable', _inr(bill.balancePayableInr), bold: true),
          pw.SizedBox(height: 8),
          pw.Text('Amount in Words: ${bill.amountInWords}'),
          pw.SizedBox(height: 12),
          pw.Text(
            bill.settled ? 'STATUS: PAID / SETTLED' : 'STATUS: BALANCE DUE',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          ),
        ],
      ),
    );
    return document.save();
  }

  static Future<Uint8List> generateAllReports({
    required PropertySnapshot snapshot,
    required ShiftDiffReport? diffReport,
    required CustomerBill? customerBill,
  }) async {
    final document = pw.Document();
    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (_) => [
          pw.Text(
            'HOTEL REPORTS',
            style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold),
          ),
          pw.Text(snapshot.propertyName),
          pw.Text('GSTIN: ${snapshot.propertyGstin}'),
          pw.Text(snapshot.propertyAddress),
          pw.Divider(),
          pw.Text(
            'SHIFT DIFF REPORT',
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          if (diffReport == null)
            pw.Text('No shift diff report is available.')
          else ...[
            _kv('Baseline', diffReport.baselineLabel),
            _kv('Captured At', diffReport.baselineCapturedAt),
            _kv(
              'Occupied Room Delta',
              diffReport.deltaOccupiedRooms.toString(),
            ),
            _kv('Gross Billed Delta', _inr(diffReport.deltaGrossBilledInr)),
            _kv('Collections Delta', _inr(diffReport.deltaCollectedInr)),
            _kv('Open Balance Delta', _inr(diffReport.deltaOpenBalanceInr)),
            pw.SizedBox(height: 10),
            pw.Text('Room & Tariff Diffs'),
            pw.TableHelper.fromTextArray(
              headers: const ['Room', 'Tier', 'Changes'],
              data: diffReport.roomDiffs
                  .map(
                    (item) => [
                      item.roomNumber,
                      _tier(item.tier),
                      item.changes.join(', '),
                    ],
                  )
                  .toList(),
            ),
            pw.SizedBox(height: 10),
            pw.Text('Reservation Movement'),
            pw.TableHelper.fromTextArray(
              headers: const ['Confirmation', 'Guest', 'Change', 'Summary'],
              data: diffReport.reservationDiffs
                  .map(
                    (item) => [
                      item.confirmationCode,
                      item.guestName,
                      item.changeType,
                      item.summary,
                    ],
                  )
                  .toList(),
            ),
            pw.SizedBox(height: 10),
            pw.Text('Folio Postings'),
            pw.TableHelper.fromTextArray(
              headers: const ['Guest', 'Category', 'Description', 'Amount'],
              data: diffReport.folioDiffs
                  .map(
                    (item) => [
                      item.guest,
                      item.category,
                      item.description,
                      _inr(item.amountInr),
                    ],
                  )
                  .toList(),
            ),
          ],
          pw.NewPage(),
          pw.Text(
            'GST & AUDIT REPORT',
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          ..._gstAuditWidgets(snapshot),
          pw.NewPage(),
          pw.Text(
            'CUSTOMER BILL',
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          if (customerBill == null)
            pw.Text('No customer bill is selected.')
          else
            ..._customerBillWidgets(customerBill),
        ],
      ),
    );
    return document.save();
  }

  static List<pw.Widget> _gstAuditWidgets(PropertySnapshot snapshot) {
    final charges = snapshot.folioItems.where((item) => item.amount > 0);
    final payments = snapshot.folioItems.where((item) => item.amount < 0);
    final totalGst = charges
        .where((item) => item.category.toUpperCase().contains('GST'))
        .fold<double>(0, (sum, item) => sum + item.amount);
    final totalGross = charges.fold<double>(
      0,
      (sum, item) => sum + item.amount,
    );
    final totalCollected = payments.fold<double>(
      0,
      (sum, item) => sum + item.amount.abs(),
    );
    return [
      _kv('Gross Revenue', _inr(totalGross)),
      _kv('Total GST', _inr(totalGst)),
      _kv('CGST / SGST', '${_inr(totalGst / 2)} each'),
      _kv('Collected', _inr(totalCollected)),
      pw.SizedBox(height: 12),
      pw.TableHelper.fromTextArray(
        headers: const ['Room', 'Tier', 'Rate', 'GST'],
        data: snapshot.rooms
            .map(
              (room) => [
                room.number,
                _tier(room.tier),
                _inr(room.nightlyRate),
                '${HotelApiService.getGstSlabPercent(room.nightlyRate, config: snapshot.gstConfig, overridePct: room.gstRateOverridePct)}%',
              ],
            )
            .toList(),
      ),
    ];
  }

  static List<pw.Widget> _customerBillWidgets(CustomerBill bill) => [
    _kv('Invoice Number', bill.invoiceNumber),
    _kv('Bill Date', bill.billDate),
    _kv('Guest', bill.reservation.guestName),
    _kv('Booking / PNR', bill.reservation.confirmationCode),
    _kv('Room', bill.reservation.roomNumber ?? '-'),
    pw.SizedBox(height: 12),
    pw.TableHelper.fromTextArray(
      headers: const ['Description', 'SAC', 'Qty', 'Amount'],
      data: bill.charges
          .map(
            (item) => [
              item.description,
              item.sacCode ?? '996311',
              item.quantity,
              _inr(item.amount),
            ],
          )
          .toList(),
    ),
    pw.SizedBox(height: 12),
    _kv('Taxable Value', _inr(bill.taxableSubtotalInr)),
    _kv('CGST', _inr(bill.cgstInr)),
    _kv('SGST', _inr(bill.sgstInr)),
    _kv('Gross Total', _inr(bill.grossTotalInr), bold: true),
    _kv('Paid', _inr(bill.paidTotalInr)),
    _kv('Balance', _inr(bill.balancePayableInr), bold: true),
    pw.SizedBox(height: 8),
    pw.Text('Amount in Words: ${bill.amountInWords}'),
  ];

  static pw.Widget _kv(String label, String value, {bool bold = false}) =>
      pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 2),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(label),
            pw.Text(
              value,
              style: bold ? pw.TextStyle(fontWeight: pw.FontWeight.bold) : null,
            ),
          ],
        ),
      );

  static String _inr(double value) =>
      HotelApiService.formatInr(value).replaceAll('₹', 'INR ');

  static String _tier(String tier) => tier.replaceAll('_', ' ');

  static String _safeFilename(String name) =>
      '${name.replaceAll(RegExp(r'[^\w.-]+'), '_').replaceAll(RegExp(r'_+$'), '')}.pdf';
}
