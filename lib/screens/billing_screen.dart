import 'package:flutter/material.dart';
import '../models/hotel_models.dart';
import '../service/hotel_api_service.dart';
import '../widgets/paginated_list_view.dart';
import 'customer_bill_sheet.dart';

class BillingScreen extends StatefulWidget {
  final List<GuestReservation> reservations;
  final List<FolioLineItem> folioItems;
  final PropertyCatalog catalog;
  final HotelApiService api;
  final Future<void> Function(
    String reservationId,
    String category,
    String description,
    int quantity,
    double unitPrice,
    String? paymentMethod,
  )
  onAddFolioItem;
  final Future<void> Function(String reservationId, String paymentMethod)
  onSettleFolio;

  const BillingScreen({
    super.key,
    required this.reservations,
    required this.folioItems,
    required this.catalog,
    required this.api,
    required this.onAddFolioItem,
    required this.onSettleFolio,
  });

  @override
  State<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends State<BillingScreen> {
  String? _loadingBillFor;
  final Map<String, String> _selectedPaymentMethods = {};

  Future<void> _openCustomerBill(GuestReservation guest) async {
    setState(() => _loadingBillFor = guest.id);
    try {
      final bill = await widget.api.fetchCustomerBill(guest.id);
      if (mounted) {
        await showCustomerBillModal(context, bill);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Unable to generate bill: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _loadingBillFor = null);
      }
    }
  }

  void _openAddFolioItemSheet(GuestReservation guest) {
    final categories = widget.catalog.folioCategories;
    String selectedCategory = categories.isNotEmpty
        ? categories.first.name
        : 'Room Charge';
    final descCtrl = TextEditingController();
    final qtyCtrl = TextEditingController(text: '1');
    final priceCtrl = TextEditingController(text: '1200');
    String selectedMethod = widget.catalog.paymentMethods.isNotEmpty
        ? widget.catalog.paymentMethods.first
        : 'UPI (GPay / PhonePe)';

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
            final isCredit = categories.any(
              (c) => c.name == selectedCategory && c.type == 'credit',
            );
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
                          'Post Charge / Credit · ${guest.guestName}',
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
                      value: selectedCategory,
                      decoration: const InputDecoration(
                        labelText: 'Folio Category (Catalog)',
                        border: OutlineInputBorder(),
                      ),
                      items: categories
                          .map(
                            (c) => DropdownMenuItem(
                              value: c.name,
                              child: Text(
                                '${c.name}${c.sacCode != null ? " (SAC ${c.sacCode})" : ""}',
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null)
                          setModalState(() => selectedCategory = val);
                      },
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: descCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                        hintText: 'e.g. Masala Chai & Dinner Platter',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: qtyCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Qty',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: priceCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Unit Amount (₹)',
                              prefixText: '₹ ',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (isCredit &&
                        widget.catalog.paymentMethods.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        value: selectedMethod,
                        decoration: const InputDecoration(
                          labelText: 'Payment Method',
                          border: OutlineInputBorder(),
                        ),
                        items: widget.catalog.paymentMethods
                            .map(
                              (m) => DropdownMenuItem(value: m, child: Text(m)),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null)
                            setModalState(() => selectedMethod = val);
                        },
                      ),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: FilledButton(
                        onPressed: () async {
                          final price = double.tryParse(priceCtrl.text.trim());
                          final qty = int.tryParse(qtyCtrl.text.trim()) ?? 1;
                          if (price == null || price <= 0) return;
                          Navigator.of(ctx).pop();
                          await widget.onAddFolioItem(
                            guest.id,
                            selectedCategory,
                            descCtrl.text.trim().isEmpty
                                ? selectedCategory
                                : descCtrl.text.trim(),
                            qty,
                            price,
                            isCredit ? selectedMethod : null,
                          );
                        },
                        child: Text(
                          isCredit
                              ? 'Post Payment / Credit'
                              : 'Post Charge to Folio',
                        ),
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
    final activeGuests = widget.reservations
        .where((r) => r.stage.trim().toLowerCase() == 'checked-in')
        .toList();

    if (activeGuests.isEmpty) {
      return const Center(
        child: Text(
          'No checked-in guest folios yet.',
          style: TextStyle(color: Color(0xFF64748B)),
        ),
      );
    }

    final paymentMethods = widget.catalog.paymentMethods.isNotEmpty
        ? widget.catalog.paymentMethods
        : ['UPI (GPay / PhonePe)'];

    return PaginatedListView<GuestReservation>(
      items: activeGuests,
      searchHint: 'Search guest, room, or confirmation',
      emptyMessage: 'No guest folios match the search.',
      searchPredicate: (guest, query) =>
          guest.guestName.toLowerCase().contains(query) ||
          guest.confirmationCode.toLowerCase().contains(query) ||
          (guest.roomNumber?.toLowerCase().contains(query) ?? false),
      padding: const EdgeInsets.all(16),
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, guest) {
        final items = widget.folioItems
            .where((f) => f.reservationId == guest.id)
            .toList();
        final balance = items.fold<double>(0, (sum, item) => sum + item.amount);
        final isLoadingBill = _loadingBillFor == guest.id;
        final chosenMethod =
            _selectedPaymentMethods[guest.id] ?? paymentMethods.first;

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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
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
                          Text(
                            'Room ${guest.roomNumber ?? "-"} · ${guest.confirmationCode}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      HotelApiService.formatInr(balance),
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: balance > 0.5
                            ? const Color(0xFFB45309)
                            : const Color(0xFF15803D),
                      ),
                    ),
                  ],
                ),
                const Divider(height: 22),
                ...items.map(
                  (item) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            item.description,
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                        Text(
                          HotelApiService.formatInr(item.amount),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                if (balance > 0.5) ...[
                  DropdownButtonFormField<String>(
                    value: paymentMethods.contains(chosenMethod)
                        ? chosenMethod
                        : paymentMethods.first,
                    decoration: const InputDecoration(
                      isDense: true,
                      labelText: 'Settlement Mode',
                      border: OutlineInputBorder(),
                    ),
                    items: paymentMethods
                        .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => _selectedPaymentMethods[guest.id] = val);
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                ],
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _openAddFolioItemSheet(guest),
                        icon: const Icon(Icons.add_circle_outline, size: 18),
                        label: const Text('Add Charge'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: isLoadingBill
                            ? null
                            : () => _openCustomerBill(guest),
                        icon: isLoadingBill
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.receipt_long_outlined, size: 18),
                        label: const Text('Customer Bill'),
                      ),
                    ),
                  ],
                ),
                if (balance > 0.5) ...[
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: FilledButton(
                      onPressed: () =>
                          widget.onSettleFolio(guest.id, chosenMethod),
                      child: Text(
                        'Settle ${HotelApiService.formatInr(balance)}',
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
