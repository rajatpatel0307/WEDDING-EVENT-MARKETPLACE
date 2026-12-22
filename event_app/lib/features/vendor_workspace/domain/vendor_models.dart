import 'dart:convert';

import '../../../core/utils/money_value.dart';

Map<String, dynamic> vendorObject(Object? value) =>
    value is Map<String, dynamic>
    ? value
    : throw const FormatException('Invalid vendor response.');
List<Map<String, dynamic>> vendorRows(Object? value) =>
    List.unmodifiable((value as List? ?? const []).map(vendorObject));
String vendorText(Object? value) => value?.toString() ?? '';
bool vendorFlag(Object? value) => value == true || value == 1;

/// SQL calendar days have no zone; recorded instants display in Asia/Kolkata.
String? vendorDay(Object? value) {
  final text = vendorText(value);
  if (text.isEmpty) {
    return null;
  }
  final date = DateTime.tryParse(text);
  if (date == null) {
    return null;
  }
  if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(text)) {
    return date.toIso8601String().substring(0, 10) == text ? text : null;
  }
  return date
      .toUtc()
      .add(const Duration(hours: 5, minutes: 30))
      .toIso8601String()
      .substring(0, 10);
}

int vendorCount(Object? value) {
  final n = num.tryParse('$value');
  if (n == null || !n.isFinite || n != n.roundToDouble() || n < 0) {
    throw const FormatException('Invalid vendor count.');
  }
  return n.toInt();
}

/// Keeps unknown server statuses visible; only explicit approval grants access.
class VendorAccess {
  VendorAccess.fromJson(Map<String, dynamic> j)
    : id = vendorText(j['id']),
      status = vendorText(j['verificationStatus']),
      active = vendorFlag(j['active']),
      service = vendorText(j['serviceStatus']),
      booking = vendorText(j['bookingStatus']),
      serviceReason = vendorText(j['serviceReason']),
      bookingReason = vendorText(j['bookingReason']);
  final String id, status, service, booking, serviceReason, bookingReason;
  final bool active;
  bool get approved => status == 'Approved' && active;
}

class VendorDocument {
  VendorDocument.fromJson(Map<String, dynamic> j)
    : id = vendorText(j['id']),
      type = vendorText(j['type']),
      status = vendorText(j['status']),
      reason = vendorText(j['reason']);
  final String id, type, status, reason;
}

class VendorVerification {
  VendorVerification.fromJson(Map<String, dynamic> j)
    : status = vendorText(j['status']),
      reason = vendorText(j['reason']),
      updatedAt = vendorText(j['updatedAt']),
      editable = j['editable'] == true,
      incomplete = j['incomplete'] == true,
      fields = Map.unmodifiable(vendorObject(j['fields'])),
      categories = List.unmodifiable((j['categories'] as List).map(vendorText)),
      documents = List.unmodifiable(
        vendorRows(j['documents']).map(VendorDocument.fromJson),
      ),
      history = vendorRows(j['history']);
  final String status, reason, updatedAt;
  final bool editable, incomplete;
  final Map<String, dynamic> fields;
  final List<String> categories;
  final List<VendorDocument> documents;
  final List<Map<String, dynamic>> history;
  List<String> get missingDocuments =>
      ['PAN', 'Identity Proof', 'Address Proof']
          .where(
            (type) =>
                !documents.any((d) => d.type == type && d.status != 'Rejected'),
          )
          .toList();
}

class VendorPage {
  VendorPage.fromJson(Map<String, dynamic> j)
    : rows = vendorRows(j['rows']),
      total = vendorCount(j['total']),
      page = vendorCount(j['page']),
      pageSize = vendorCount(j['pageSize']),
      canCreate = j['canCreate'] == true,
      stats = Map.unmodifiable(
        (j['stats'] ?? j['summary'] ?? <String, dynamic>{})
            as Map<String, dynamic>,
      );
  final List<Map<String, dynamic>> rows;
  final int total, page, pageSize;
  final bool canCreate;
  final Map<String, dynamic> stats;
  bool get hasMore => page * pageSize < total;
}

class VendorDashboard {
  VendorDashboard.fromJson(Map<String, dynamic> j)
    : stats = Map.unmodifiable(vendorObject(j['stats'])),
      series = vendorRows(j['series']),
      requests = vendorRows(j['requests']),
      upcoming = vendorRows(j['upcoming']),
      byService = vendorRows(j['byService']),
      byCategory = vendorRows(j['byCategory']),
      from = vendorText(j['from']),
      to = vendorText(j['to']);
  final Map<String, dynamic> stats;
  final List<Map<String, dynamic>> series,
      requests,
      upcoming,
      byService,
      byCategory;
  final String from, to;
}

class VendorEarnings {
  VendorEarnings.fromJson(Map<String, dynamic> j)
    : captured = MoneyValue.parse(j['captured']),
      refunded = MoneyValue.parse(j['refunded']),
      commission = MoneyValue.parse(j['commission']),
      available = MoneyValue.parse(j['available']),
      held = MoneyValue.parse(j['held']),
      processing = MoneyValue.parse(j['processing']),
      paid = MoneyValue.parse(j['paid']),
      failed = j['failed'] == null ? null : vendorCount(j['failed']);
  final MoneyValue? captured,
      refunded,
      commission,
      available,
      held,
      processing,
      paid;
  final int? failed;
}

/// Only backend-supported editable keys are serialized. Read-only status,
/// identifiers, actions and history are never sent back as editable data.
class VendorListingDraft {
  VendorListingDraft(Map<String, dynamic> document)
    : values = vendorObject(jsonDecode(jsonEncode(document)));
  final Map<String, dynamic> values;
  Map<String, dynamic> toJson() => {
    for (final key in const [
      'name',
      'categoryId',
      'subcategoryId',
      'shortDescription',
      'description',
      'offer',
      'serviceType',
      'attributes',
      'pricing',
      'location',
      'availability',
      'policies',
      'items',
      'seo',
    ])
      if (values.containsKey(key)) key: values[key],
    if (values['updatedAt'] != null) 'expectedUpdatedAt': values['updatedAt'],
  };
  String? validate() {
    if (vendorText(values['name']).trim().length < 2) {
      return 'Enter a service name.';
    }
    if (values['categoryId'] == null) return 'Choose an assigned category.';
    final slug = vendorText((values['seo'] as Map?)?['slug']);
    if (!RegExp(r'^[a-z0-9]+(?:-[a-z0-9]+)*$').hasMatch(slug) ||
        slug.length < 2) {
      return 'Enter a valid URL slug.';
    }
    final offer = values['offer'] as Map?;
    final sell = offer?['sell'] as Map?;
    if (sell != null) {
      final stock = num.tryParse('${sell['stock']}');
      if (stock == null ||
          !stock.isFinite ||
          stock < 0 ||
          stock != stock.roundToDouble()) {
        return 'Stock must be a whole number of zero or more.';
      }
      MoneyValue? price;
      try {
        price = MoneyValue.parse(sell['price']);
      } on FormatException {
        return 'Use at most two decimal places for selling price.';
      }
      if (price == null || price.minor <= 0) {
        return 'Enter a positive selling price.';
      }
    }
    return null;
  }

  static Map<String, dynamic> blank() => {
    'name': '',
    'categoryId': null,
    'subcategoryId': null,
    'shortDescription': '',
    'description': '',
    'serviceType': 'On site',
    'attributes': <String, dynamic>{},
    'pricing': <String, dynamic>{
      'basePrice': 0,
      'unitPrice': 0,
      'unit': 'Per Event',
      'minimumQuantity': 1,
      'maximumQuantity': 1,
    },
    'location': <String, dynamic>{
      'city': '',
      'state': '',
      'country': 'India',
      'address': '',
      'zip': '',
      'mode': 'Both',
    },
    'availability': <String, dynamic>{
      'days': [1, 2, 3, 4, 5],
      'start': '09:00',
      'end': '20:00',
      'advanceDays': 180,
      'noticeHours': 24,
    },
    'policies': <String, dynamic>{
      'cancellation': '',
      'refund': '',
      'terms': '',
    },
    'seo': <String, dynamic>{
      'title': '',
      'description': '',
      'keywords': '',
      'slug': '',
    },
    'items': <Map<String, dynamic>>[],
  };
}

class VendorPackageDraft {
  VendorPackageDraft(this.values);
  final Map<String, dynamic> values;
  String? validate() {
    if (vendorText(values['name']).trim().length < 2) {
      return 'Enter a package name.';
    }
    final price = num.tryParse('${values['price']}'),
        discount = num.tryParse('${values['discount']}');
    if (price == null || !price.isFinite || price < 0) {
      return 'Enter a valid package price.';
    }
    if (discount == null ||
        !discount.isFinite ||
        discount < 0 ||
        discount > 100) {
      return 'Discount must be between 0 and 100.';
    }
    final minimum = num.tryParse('${values['minimumGuests']}'),
        maximum = num.tryParse('${values['maximumGuests']}');
    if (minimum != null && maximum != null && minimum > maximum) {
      return 'Maximum guests must be at least minimum guests.';
    }
    return null;
  }

  Map<String, Object?> toJson() => {
    for (final key in [
      'serviceId',
      'name',
      'description',
      'price',
      'discount',
      'minimumGuests',
      'maximumGuests',
      'duration',
      'featured',
      'active',
      'optionalItems',
      'terms',
      'images',
    ])
      if (values.containsKey(key)) key: values[key],
    'items': [
      for (final item in vendorRows(values['items']))
        {
          for (final key in ['name', 'description', 'quantity', 'unit'])
            if (item.containsKey(key)) key: item[key],
        },
    ],
    if (values['updatedAt'] != null) 'expectedUpdatedAt': values['updatedAt'],
  };
}

List<String> vendorFulfillmentActions(String status, String payment) => [
  if (payment == 'Paid')
    ...switch (status) {
      'Pending' => ['Processing'],
      'Processing' => ['Shipped'],
      'Shipped' => ['OutForDelivery'],
      'OutForDelivery' => ['Delivered'],
      _ => <String>[],
    },
  if (['Pending', 'Processing', 'Shipped', 'OutForDelivery'].contains(status))
    'Cancelled',
];
