import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../models/hotel_models.dart';
import '../service/pdf_export_service.dart';

final NumberFormat _inr2 = NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: 2,
);

String formatBillTier(String raw) {
  switch (raw.toUpperCase()) {
    case 'COURTYARD_TWIN':
      return 'Courtyard Twin';
    case 'HERITAGE_KING':
      return 'Heritage King';
    case 'SKYLINE_SUITE':
      return 'Skyline Suite';
    case 'MAHARAJA_LOFT':
      return 'Maharaja Loft';
    default:
      return raw.replaceAll('_', ' ');
  }
}

Future<void> showCustomerBillModal(BuildContext context, CustomerBill bill) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => DraggableScrollableSheet(
      initialChildSize: 0.9,
      minChildSize: 0.55,
      maxChildSize: 0.96,
      expand: false,
      builder: (_, scrollController) => Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
            ),
            child: Row(
              children: [
                const Icon(Icons.receipt_long, color: Color(0xFF0F766E)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Tax Invoice · ${bill.invoiceNumber}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              controller: scrollController,
              padding: const EdgeInsets.all(16),
              child: CustomerBillWidget(bill: bill),
            ),
          ),
        ],
      ),
    ),
  );
}

class CustomerBillWidget extends StatelessWidget {
  final CustomerBill bill;

  const CustomerBillWidget({super.key, required this.bill});

  String _buildPlainTextSummary() {
    final buf = StringBuffer()
      ..writeln('TAX INVOICE — ${bill.propertyName}')
      ..writeln('GSTIN: ${bill.propertyGstin} | ${bill.propertyAddress}')
      ..writeln(
        'Invoice No: ${bill.invoiceNumber} | Bill Date: ${bill.billDate}',
      )
      ..writeln(
        'Guest: ${bill.reservation.guestName} (${bill.reservation.confirmationCode})',
      )
      ..writeln(
        'Room: ${bill.reservation.roomNumber ?? "Assigned"} (${formatBillTier(bill.reservation.roomTier)}) · ${bill.reservation.checkInDate} to ${bill.reservation.checkOutDate} (${bill.reservation.nights} Nights)',
      );
    if (bill.reservation.companyGstin != null &&
        bill.reservation.companyGstin!.isNotEmpty) {
      buf.writeln('Buyer GSTIN: ${bill.reservation.companyGstin}');
    }
    buf.writeln('\nCHARGES:');
    for (final item in bill.charges) {
      buf.writeln(
        '- ${item.description} (SAC ${item.sacCode ?? "996311"}): ${_inr2.format(item.amount)}',
      );
    }
    if (bill.payments.isNotEmpty) {
      buf.writeln('\nPAYMENTS RECEIVED:');
      for (final p in bill.payments) {
        buf.writeln(
          '- ${p.description} (${p.paymentMethod ?? "UPI"}): ${_inr2.format(p.amount.abs())}',
        );
      }
    }
    buf
      ..writeln('\nTaxable Value: ${_inr2.format(bill.taxableSubtotalInr)}')
      ..writeln(
        'CGST: ${_inr2.format(bill.cgstInr)} | SGST: ${_inr2.format(bill.sgstInr)}',
      )
      ..writeln('Gross Total: ${_inr2.format(bill.grossTotalInr)}')
      ..writeln(
        'Paid: ${_inr2.format(bill.paidTotalInr)} | Balance Payable: ${_inr2.format(bill.balancePayableInr)}',
      )
      ..writeln('Amount in Words: ${bill.amountInWords}');
    return buf.toString();
  }

  Future<void> _printBill(BuildContext context) async {
    try {
      await PdfExportService.printCustomerBill(bill);
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unable to print customer bill: $error')),
        );
      }
    }
  }

  Future<void> _shareBill(BuildContext context) async {
    try {
      final shared = await PdfExportService.shareCustomerBill(bill);
      if (context.mounted && !shared) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('PDF sharing was not available.')),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unable to export customer bill: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFCBD5E1)),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      bill.propertyName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      bill.propertyAddress,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF475569),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Supplier GSTIN: ${bill.propertyGstin}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0F766E),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: bill.settled
                      ? const Color(0xFFDCFCE7)
                      : const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  bill.settled ? 'PAID / SETTLED' : 'BALANCE DUE',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: bill.settled
                        ? const Color(0xFF166534)
                        : const Color(0xFF92400E),
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 22),
          _kvRow('Invoice Number', bill.invoiceNumber),
          _kvRow('Bill Date', bill.billDate),
          _kvRow('Guest Name', bill.reservation.guestName),
          _kvRow('Booking / PNR', bill.reservation.confirmationCode),
          _kvRow(
            'Room & Stay',
            'Room ${bill.reservation.roomNumber ?? "-"} (${formatBillTier(bill.reservation.roomTier)}) · ${bill.reservation.nights} Nights',
          ),
          _kvRow(
            'Check-In / Out',
            '${bill.reservation.checkInDate} → ${bill.reservation.checkOutDate}',
          ),
          if (bill.reservation.companyGstin != null &&
              bill.reservation.companyGstin!.isNotEmpty)
            _kvRow('Guest Company GSTIN', bill.reservation.companyGstin!),
          const Divider(height: 22),
          const Text(
            'Itemized Folio Charges (SAC)',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 8),
          if (bill.charges.isEmpty)
            const Text(
              'No charges posted yet.',
              style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            )
          else
            ...bill.charges.map(
              (c) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            c.description,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Text(
                            '${c.category} · SAC ${c.sacCode ?? "996311"} · Qty ${c.quantity}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      _inr2.format(c.amount),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (bill.payments.isNotEmpty) ...[
            const Divider(height: 20),
            const Text(
              'Payments Received',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 6),
            ...bill.payments.map(
              (p) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        '${p.description} (${p.paymentMethod ?? "UPI"})',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF334155),
                        ),
                      ),
                    ),
                    Text(
                      '-${_inr2.format(p.amount.abs())}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF15803D),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const Divider(height: 22),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: [
                _kvRow('Taxable Value', _inr2.format(bill.taxableSubtotalInr)),
                _kvRow('CGST', _inr2.format(bill.cgstInr)),
                _kvRow('SGST', _inr2.format(bill.sgstInr)),
                const Divider(height: 14),
                _kvRow(
                  'Gross Invoice Total',
                  _inr2.format(bill.grossTotalInr),
                  bold: true,
                ),
                _kvRow('Total Paid', _inr2.format(bill.paidTotalInr)),
                _kvRow(
                  'Balance Payable',
                  _inr2.format(bill.balancePayableInr),
                  bold: true,
                  valueColor: bill.settled
                      ? const Color(0xFF15803D)
                      : const Color(0xFFB45309),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Amount in Words: ${bill.amountInWords}',
            style: const TextStyle(
              fontSize: 12,
              fontStyle: FontStyle.italic,
              color: Color(0xFF334155),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () async {
                  await Clipboard.setData(
                    ClipboardData(text: _buildPlainTextSummary()),
                  );
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Customer GST invoice copied to clipboard',
                        ),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.copy_outlined, size: 18),
                label: const Text('Copy'),
              ),
              OutlinedButton.icon(
                onPressed: () => _printBill(context),
                icon: const Icon(Icons.print_outlined, size: 18),
                label: const Text('Print'),
              ),
              FilledButton.icon(
                onPressed: () => _shareBill(context),
                icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                label: const Text('Export / Share PDF'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _kvRow(
    String label,
    String value, {
    bool bold = false,
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              color: const Color(0xFF475569),
              fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 12.5,
                color: valueColor ?? const Color(0xFF0F172A),
                fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
