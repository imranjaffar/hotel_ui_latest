class RoomTierDef {
  final String name;
  final double defaultRate;
  final double rackRate;
  final int defaultSqm;
  final int defaultMaxGuests;
  final String? image;

  RoomTierDef({
    required this.name,
    required this.defaultRate,
    required this.rackRate,
    required this.defaultSqm,
    required this.defaultMaxGuests,
    this.image,
  });

  factory RoomTierDef.fromJson(Map<String, dynamic> json) {
    final defRate = ((json['defaultRate'] ?? json['defaultRateInr'] ?? 6000) as num).toDouble();
    final rack = ((json['rackRate'] ?? json['rackRateInr'] ?? defRate) as num).toDouble();
    return RoomTierDef(
      name: (json['name'] ?? 'Standard Room').toString(),
      defaultRate: defRate,
      rackRate: rack,
      defaultSqm: ((json['defaultSqm'] ?? 36) as num).toInt(),
      defaultMaxGuests: ((json['defaultMaxGuests'] ?? 2) as num).toInt(),
      image: json['image'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'defaultRate': defaultRate.round(),
        'rackRate': rackRate.round(),
        'defaultSqm': defaultSqm,
        'defaultMaxGuests': defaultMaxGuests,
        if (image != null) 'image': image,
      };
}

class FolioCategoryDef {
  final String name;
  final String? sacCode;
  final String type; // "charge" or "credit"

  FolioCategoryDef({
    required this.name,
    this.sacCode,
    required this.type,
  });

  factory FolioCategoryDef.fromJson(Map<String, dynamic> json) {
    return FolioCategoryDef(
      name: (json['name'] ?? 'Charge').toString(),
      sacCode: json['sacCode']?.toString(),
      type: (json['type'] ?? 'charge').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        if (sacCode != null && sacCode!.isNotEmpty) 'sacCode': sacCode,
        'type': type,
      };
}

class PropertyCatalog {
  final List<RoomTierDef> roomTiers;
  final List<String> wings;
  final Map<String, String> wingPhotos;
  final bool showHotelWing;
  final List<String> roomStatuses;
  final List<String> housekeepingStates;
  final List<String> idTypes;
  final List<String> loyaltyTiers;
  final List<String> bookingSources;
  final List<String> paymentMethods;
  final List<FolioCategoryDef> folioCategories;
  final List<String> attendants;
  final List<int> gstSlabsPct;

  PropertyCatalog({
    required this.roomTiers,
    required this.wings,
    this.wingPhotos = const {},
    this.showHotelWing = true,
    required this.roomStatuses,
    required this.housekeepingStates,
    required this.idTypes,
    required this.loyaltyTiers,
    required this.bookingSources,
    required this.paymentMethods,
    required this.folioCategories,
    required this.attendants,
    required this.gstSlabsPct,
  });

  factory PropertyCatalog.defaults() {
    return PropertyCatalog(
      roomTiers: [
        RoomTierDef(name: 'Courtyard Twin', defaultRate: 5400, rackRate: 6200, defaultSqm: 34, defaultMaxGuests: 3),
        RoomTierDef(name: 'Heritage King', defaultRate: 6800, rackRate: 7800, defaultSqm: 38, defaultMaxGuests: 2),
        RoomTierDef(name: 'Skyline Suite', defaultRate: 12500, rackRate: 14500, defaultSqm: 64, defaultMaxGuests: 4),
        RoomTierDef(name: 'Maharaja Loft', defaultRate: 24000, rackRate: 28000, defaultSqm: 112, defaultMaxGuests: 4),
      ],
      wings: ['Haveli Courtyard', 'Seaface Skyline', 'Maharaja Terrace'],
      wingPhotos: const {},
      showHotelWing: true,
      roomStatuses: ['Available', 'Occupied', 'Reserved', 'Turnover', 'Maintenance'],
      housekeepingStates: ['Inspected', 'Clean', 'Dirty', 'In Progress'],
      idTypes: ['Aadhaar Card', 'Passport + Form C', 'Driving Licence', 'Voter ID'],
      loyaltyTiers: ['Member', 'Gold', 'Platinum'],
      bookingSources: ['Walk-in', 'Direct Phone / WhatsApp', 'Aurelia Direct', 'MakeMyTrip', 'Corporate B2B'],
      paymentMethods: ['UPI (GPay / PhonePe)', 'RuPay / Visa Card', 'Cash (INR)', 'Corporate NEFT'],
      folioCategories: [
        FolioCategoryDef(name: 'Room Charge', sacCode: '996311', type: 'charge'),
        FolioCategoryDef(name: 'CGST / SGST', sacCode: '996311', type: 'charge'),
        FolioCategoryDef(name: 'Dining & Chai', sacCode: '996331', type: 'charge'),
        FolioCategoryDef(name: 'Ayurveda Spa', sacCode: '999722', type: 'charge'),
        FolioCategoryDef(name: 'Airport Transfer', sacCode: '996412', type: 'charge'),
        FolioCategoryDef(name: 'Payment', sacCode: null, type: 'credit'),
      ],
      attendants: ['Priya S.', 'Ramesh K.', 'Sunita D.', 'Vikram R.'],
      gstSlabsPct: [0, 5, 12, 18, 28],
    );
  }

  factory PropertyCatalog.fromJson(Map<String, dynamic>? json) {
    if (json == null) return PropertyCatalog.defaults();
    final defs = PropertyCatalog.defaults();

    List<String> strList(String key, List<String> fallback, {bool allowEmpty = false}) {
      final raw = json[key];
      if (raw is List && (allowEmpty || raw.isNotEmpty)) {
        return raw.map((e) => e.toString()).toList();
      }
      return fallback;
    }

    final rawWingPhotos = json['wingPhotos'];
    final wingPhotos = <String, String>{};
    if (rawWingPhotos is Map) {
      rawWingPhotos.forEach((k, v) {
        if (v != null && v.toString().trim().isNotEmpty) {
          wingPhotos[k.toString()] = v.toString();
        }
      });
    }

    final tiersRaw = json['roomTiers'];
    final tiers = tiersRaw is List && tiersRaw.isNotEmpty
        ? tiersRaw.map((e) => RoomTierDef.fromJson(e as Map<String, dynamic>)).toList()
        : defs.roomTiers;

    final catsRaw = json['folioCategories'];
    final cats = catsRaw is List && catsRaw.isNotEmpty
        ? catsRaw.map((e) => FolioCategoryDef.fromJson(e as Map<String, dynamic>)).toList()
        : defs.folioCategories;

    final slabsRaw = json['gstSlabsPct'];
    final slabs = slabsRaw is List && slabsRaw.isNotEmpty
        ? slabsRaw.map((e) => (e as num).toInt()).toList()
        : defs.gstSlabsPct;

    return PropertyCatalog(
      roomTiers: tiers,
      wings: strList('wings', defs.wings, allowEmpty: true),
      wingPhotos: wingPhotos,
      showHotelWing: json['showHotelWing'] as bool? ?? true,
      roomStatuses: strList('roomStatuses', defs.roomStatuses),
      housekeepingStates: strList('housekeepingStates', defs.housekeepingStates),
      idTypes: strList('idTypes', defs.idTypes),
      loyaltyTiers: strList('loyaltyTiers', defs.loyaltyTiers),
      bookingSources: strList('bookingSources', defs.bookingSources),
      paymentMethods: strList('paymentMethods', defs.paymentMethods),
      folioCategories: cats,
      attendants: strList('attendants', defs.attendants),
      gstSlabsPct: slabs,
    );
  }
}

class GstConfig {
  final double lowSlabMaxInr;
  final double midSlabMaxInr;
  final int midSlabRatePct;
  final int highSlabRatePct;

  GstConfig({
    required this.lowSlabMaxInr,
    required this.midSlabMaxInr,
    required this.midSlabRatePct,
    required this.highSlabRatePct,
  });

  factory GstConfig.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return GstConfig(
        lowSlabMaxInr: 1000,
        midSlabMaxInr: 7500,
        midSlabRatePct: 12,
        highSlabRatePct: 18,
      );
    }
    return GstConfig(
      lowSlabMaxInr: ((json['lowSlabMaxInr'] ?? json['lowSlabMax'] ?? 1000) as num).toDouble(),
      midSlabMaxInr: ((json['midSlabMaxInr'] ?? json['midSlabMax'] ?? 7500) as num).toDouble(),
      midSlabRatePct: ((json['midSlabRatePct'] ?? json['midSlabRate'] ?? 12) as num).toInt(),
      highSlabRatePct: ((json['highSlabRatePct'] ?? json['highSlabRate'] ?? 18) as num).toInt(),
    );
  }
}

class HotelRoom {
  final String number;
  final int floor;
  final String wing;
  final String tier;
  final double nightlyRate;
  final int? gstRateOverridePct;
  final int maxGuests;
  final int sqm;
  final String status;
  final String housekeeping;
  final String assignedAttendant;
  final String? image;
  final List<String> amenities;

  HotelRoom({
    required this.number,
    required this.floor,
    required this.wing,
    required this.tier,
    required this.nightlyRate,
    this.gstRateOverridePct,
    required this.maxGuests,
    required this.sqm,
    required this.status,
    required this.housekeeping,
    required this.assignedAttendant,
    this.image,
    this.amenities = const [],
  });

  factory HotelRoom.fromJson(Map<String, dynamic> json) {
    final overrideRaw = json['gstRateOverridePct'] ?? json['gstRateOverride'];
    return HotelRoom(
      number: json['number'].toString(),
      floor: ((json['floor'] ?? 1) as num).toInt(),
      wing: (json['wing'] ?? '').toString(),
      tier: (json['tier'] ?? 'Standard Room').toString(),
      nightlyRate: ((json['nightlyRate'] ?? json['nightlyRateInr'] ?? 0) as num).toDouble(),
      gstRateOverridePct: overrideRaw != null ? (overrideRaw as num).toInt() : null,
      maxGuests: ((json['maxGuests'] ?? 2) as num).toInt(),
      sqm: ((json['sqm'] ?? 36) as num).toInt(),
      status: json['status'].toString(),
      housekeeping: json['housekeeping'].toString(),
      assignedAttendant: (json['assignedAttendant'] ?? 'Unassigned').toString(),
      image: json['image']?.toString(),
      amenities: (json['amenities'] as List? ?? []).map((e) => e.toString()).toList(),
    );
  }
}

class GuestReservation {
  final String id;
  final String confirmationCode;
  final String guestName;
  final String guestPhone;
  final String guestEmail;
  final String idType;
  final String? idLast4;
  final String? companyGstin;
  final String loyaltyTier;
  final String source;
  final String roomTier;
  final String? roomNumber;
  final String checkInDate;
  final String checkOutDate;
  final int nights;
  final double nightlyRate;
  final String stage;
  final bool idVerified;
  final bool digitalKeyIssued;
  final String? digitalKeyCode;

  GuestReservation({
    required this.id,
    required this.confirmationCode,
    required this.guestName,
    required this.guestPhone,
    required this.guestEmail,
    required this.idType,
    this.idLast4,
    this.companyGstin,
    this.loyaltyTier = 'Member',
    this.source = 'Walk-in',
    required this.roomTier,
    this.roomNumber,
    required this.checkInDate,
    required this.checkOutDate,
    required this.nights,
    required this.nightlyRate,
    required this.stage,
    required this.idVerified,
    required this.digitalKeyIssued,
    this.digitalKeyCode,
  });

  factory GuestReservation.fromJson(Map<String, dynamic> json) {
    return GuestReservation(
      id: json['id'].toString(),
      confirmationCode: json['confirmationCode'].toString(),
      guestName: json['guestName'].toString(),
      guestPhone: (json['guestPhone'] ?? '').toString(),
      guestEmail: (json['guestEmail'] ?? '').toString(),
      idType: (json['idType'] ?? 'Aadhaar Card').toString(),
      idLast4: json['idLast4'] as String?,
      companyGstin: json['companyGstin'] as String?,
      loyaltyTier: (json['loyaltyTier'] ?? 'Member').toString(),
      source: (json['source'] ?? 'Walk-in').toString(),
      roomTier: (json['roomTier'] ?? 'Any Available').toString(),
      roomNumber: json['roomNumber'] as String?,
      checkInDate: json['checkInDate'].toString(),
      checkOutDate: json['checkOutDate'].toString(),
      nights: ((json['nights'] ?? 1) as num).toInt(),
      nightlyRate: ((json['nightlyRate'] ?? json['nightlyRateInr'] ?? 0) as num).toDouble(),
      stage: json['stage'].toString(),
      idVerified: json['idVerified'] as bool? ?? false,
      digitalKeyIssued: json['digitalKeyIssued'] as bool? ?? false,
      digitalKeyCode: json['digitalKeyCode'] as String?,
    );
  }
}

class FolioLineItem {
  final String id;
  final String reservationId;
  final String category;
  final String description;
  final String? sacCode;
  final int quantity;
  final double unitPrice;
  final double amount;
  final String? paymentMethod;

  FolioLineItem({
    required this.id,
    required this.reservationId,
    required this.category,
    required this.description,
    this.sacCode,
    required this.quantity,
    required this.unitPrice,
    required this.amount,
    this.paymentMethod,
  });

  factory FolioLineItem.fromJson(Map<String, dynamic> json) {
    return FolioLineItem(
      id: json['id'].toString(),
      reservationId: json['reservationId'].toString(),
      category: json['category'].toString(),
      description: json['description'].toString(),
      sacCode: json['sacCode'] as String?,
      quantity: ((json['quantity'] ?? 1) as num).toInt(),
      unitPrice: ((json['unitPrice'] ?? json['unitPriceInr'] ?? 0) as num).toDouble(),
      amount: ((json['amount'] ?? json['amountInr'] ?? 0) as num).toDouble(),
      paymentMethod: json['paymentMethod'] as String?,
    );
  }
}

class PropertySnapshot {
  final String propertyName;
  final String propertyGstin;
  final String propertyAddress;
  final GstConfig gstConfig;
  final PropertyCatalog catalog;
  final List<HotelRoom> rooms;
  final List<GuestReservation> reservations;
  final List<FolioLineItem> folioItems;

  PropertySnapshot({
    required this.propertyName,
    required this.propertyGstin,
    required this.propertyAddress,
    required this.gstConfig,
    required this.catalog,
    required this.rooms,
    required this.reservations,
    required this.folioItems,
  });

  factory PropertySnapshot.fromJson(Map<String, dynamic> json) {
    return PropertySnapshot(
      propertyName: json['propertyName'] as String? ?? 'Aurelia Heritage Hotel, Mumbai',
      propertyGstin: json['propertyGstin'] as String? ?? '27AABCA8942K1ZP',
      propertyAddress: json['propertyAddress'] as String? ?? 'Marine Drive Promenade, Mumbai 400020',
      gstConfig: GstConfig.fromJson(json['gstConfig'] as Map<String, dynamic>?),
      catalog: PropertyCatalog.fromJson(json['catalog'] as Map<String, dynamic>?),
      rooms: (json['rooms'] as List).map((e) => HotelRoom.fromJson(e)).toList(),
      reservations: (json['reservations'] as List).map((e) => GuestReservation.fromJson(e)).toList(),
      folioItems: (json['folioItems'] as List).map((e) => FolioLineItem.fromJson(e)).toList(),
    );
  }
}

class RoomDiffItem {
  final String roomNumber;
  final String tier;
  final List<String> changes;
  final double rateBeforeInr;
  final double rateNowInr;

  RoomDiffItem({
    required this.roomNumber,
    required this.tier,
    required this.changes,
    required this.rateBeforeInr,
    required this.rateNowInr,
  });

  factory RoomDiffItem.fromJson(Map<String, dynamic> json) {
    return RoomDiffItem(
      roomNumber: (json['roomNumber'] ?? '').toString(),
      tier: (json['tier'] ?? '').toString(),
      changes: (json['changes'] as List? ?? []).map((e) => e.toString()).toList(),
      rateBeforeInr: ((json['rateBeforeInr'] ?? 0) as num).toDouble(),
      rateNowInr: ((json['rateNowInr'] ?? 0) as num).toDouble(),
    );
  }
}

class ReservationDiffItem {
  final String confirmationCode;
  final String guestName;
  final String changeType;
  final String summary;

  ReservationDiffItem({
    required this.confirmationCode,
    required this.guestName,
    required this.changeType,
    required this.summary,
  });

  factory ReservationDiffItem.fromJson(Map<String, dynamic> json) {
    return ReservationDiffItem(
      confirmationCode: (json['confirmationCode'] ?? '').toString(),
      guestName: (json['guestName'] ?? '').toString(),
      changeType: (json['changeType'] ?? '').toString(),
      summary: (json['summary'] ?? '').toString(),
    );
  }
}

class FolioDiffItem {
  final String action;
  final String guest;
  final String category;
  final String description;
  final double amountInr;

  FolioDiffItem({
    required this.action,
    required this.guest,
    required this.category,
    required this.description,
    required this.amountInr,
  });

  factory FolioDiffItem.fromJson(Map<String, dynamic> json) {
    return FolioDiffItem(
      action: (json['action'] ?? '').toString(),
      guest: (json['guest'] ?? '').toString(),
      category: (json['category'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      amountInr: ((json['amountInr'] ?? 0) as num).toDouble(),
    );
  }
}

class ShiftDiffReport {
  final String baselineLabel;
  final String baselineCapturedAt;
  final int deltaOccupiedRooms;
  final double deltaGrossBilledInr;
  final double deltaCollectedInr;
  final double deltaOpenBalanceInr;
  final List<RoomDiffItem> roomDiffs;
  final List<ReservationDiffItem> reservationDiffs;
  final List<FolioDiffItem> folioDiffs;
  final List<String> settingsChanges;

  ShiftDiffReport({
    required this.baselineLabel,
    required this.baselineCapturedAt,
    required this.deltaOccupiedRooms,
    required this.deltaGrossBilledInr,
    required this.deltaCollectedInr,
    required this.deltaOpenBalanceInr,
    required this.roomDiffs,
    required this.reservationDiffs,
    required this.folioDiffs,
    required this.settingsChanges,
  });

  factory ShiftDiffReport.fromJson(Map<String, dynamic> json) {
    return ShiftDiffReport(
      baselineLabel: (json['baselineLabel'] ?? 'Shift Baseline').toString(),
      baselineCapturedAt: (json['baselineCapturedAt'] ?? '').toString(),
      deltaOccupiedRooms: ((json['deltaOccupiedRooms'] ?? 0) as num).toInt(),
      deltaGrossBilledInr: ((json['deltaGrossBilledInr'] ?? 0) as num).toDouble(),
      deltaCollectedInr: ((json['deltaCollectedInr'] ?? 0) as num).toDouble(),
      deltaOpenBalanceInr: ((json['deltaOpenBalanceInr'] ?? 0) as num).toDouble(),
      roomDiffs: (json['roomDiffs'] as List? ?? []).map((e) => RoomDiffItem.fromJson(e)).toList(),
      reservationDiffs: (json['reservationDiffs'] as List? ?? [])
          .map((e) => ReservationDiffItem.fromJson(e))
          .toList(),
      folioDiffs: (json['folioDiffs'] as List? ?? []).map((e) => FolioDiffItem.fromJson(e)).toList(),
      settingsChanges: (json['settingsChanges'] as List? ?? []).map((e) => e.toString()).toList(),
    );
  }
}

class CustomerBill {
  final String invoiceNumber;
  final String billDate;
  final String propertyName;
  final String propertyGstin;
  final String propertyAddress;
  final GuestReservation reservation;
  final List<FolioLineItem> charges;
  final List<FolioLineItem> payments;
  final double taxableSubtotalInr;
  final double cgstInr;
  final double sgstInr;
  final double totalGstInr;
  final double grossTotalInr;
  final double paidTotalInr;
  final double balancePayableInr;
  final bool settled;
  final String amountInWords;

  CustomerBill({
    required this.invoiceNumber,
    required this.billDate,
    required this.propertyName,
    required this.propertyGstin,
    required this.propertyAddress,
    required this.reservation,
    required this.charges,
    required this.payments,
    required this.taxableSubtotalInr,
    required this.cgstInr,
    required this.sgstInr,
    required this.totalGstInr,
    required this.grossTotalInr,
    required this.paidTotalInr,
    required this.balancePayableInr,
    required this.settled,
    required this.amountInWords,
  });

  factory CustomerBill.fromJson(Map<String, dynamic> json) {
    return CustomerBill(
      invoiceNumber: json['invoiceNumber'].toString(),
      billDate: json['billDate'].toString(),
      propertyName: json['propertyName'].toString(),
      propertyGstin: json['propertyGstin'].toString(),
      propertyAddress: json['propertyAddress'].toString(),
      reservation: GuestReservation.fromJson(json['reservation'] as Map<String, dynamic>),
      charges: (json['charges'] as List? ?? []).map((e) => FolioLineItem.fromJson(e)).toList(),
      payments: (json['payments'] as List? ?? []).map((e) => FolioLineItem.fromJson(e)).toList(),
      taxableSubtotalInr: ((json['taxableSubtotalInr'] ?? 0) as num).toDouble(),
      cgstInr: ((json['cgstInr'] ?? 0) as num).toDouble(),
      sgstInr: ((json['sgstInr'] ?? 0) as num).toDouble(),
      totalGstInr: ((json['totalGstInr'] ?? 0) as num).toDouble(),
      grossTotalInr: ((json['grossTotalInr'] ?? 0) as num).toDouble(),
      paidTotalInr: ((json['paidTotalInr'] ?? 0) as num).toDouble(),
      balancePayableInr: ((json['balancePayableInr'] ?? 0) as num).toDouble(),
      settled: json['settled'] as bool? ?? false,
      amountInWords: (json['amountInWords'] ?? '').toString(),
    );
  }
}
