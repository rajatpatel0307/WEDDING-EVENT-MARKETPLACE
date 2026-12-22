import '../../../core/utils/money_value.dart';

typedef PaymentTarget = ({String kind, String id});
Map<String, dynamic> jsonObject(Object? value) =>
    Map<String, dynamic>.from(value as Map);
String jsonText(Object? value) => value?.toString() ?? '';
bool jsonFlag(Object? value) => value == true || value == 1;
String recordId(Object? value) {
  final id = jsonText(value).toLowerCase();
  if (!RegExp(r'^[a-f0-9]{8}-(?:[a-f0-9]{4}-){3}[a-f0-9]{12}$').hasMatch(id)) {
    throw const FormatException('Invalid record ID.');
  }
  return id;
}

List<Map<String, dynamic>> jsonRows(Object? value) =>
    ((value ?? []) as List).map(jsonObject).toList();

class PaymentOption {
  PaymentOption.fromJson(Map<String, dynamic> j)
    : mode = jsonText(j['mode']),
      amount = MoneyValue(_minor(j['amountMinor']));
  final String mode;
  final MoneyValue amount;
  String get label => switch (mode) {
    'advance' => 'Required advance',
    'balance' => 'Remaining balance',
    '100' => 'Full outstanding balance',
    'custom' => 'Custom amount',
    _ => '$mode% of remaining balance',
  };
}

int _minor(Object? value) {
  if (value is! int || value < 0 || value > 9007199254740991) {
    throw const FormatException('Invalid minor units.');
  }
  return value;
}

class PaymentSummary {
  PaymentSummary.fromJson(Map<String, dynamic> j)
    : id = recordId(j['id']),
      number = jsonText(j['number']),
      status = jsonText(j['status']),
      paymentStatus = jsonText(j['paymentStatus']),
      total = MoneyValue.parse(j['total']),
      paid = MoneyValue.parse(j['paid']),
      advance = MoneyValue.parse(j['advance']),
      remaining = MoneyValue.parse(j['remaining']),
      tax = MoneyValue.parse(j['tax']),
      discount = MoneyValue.parse(j['discount']),
      charges = MoneyValue.parse(j['charges']),
      vendor = jsonText(j['vendor']),
      customer = jsonText(j['customer']),
      enabled = j['enabled'] == true,
      customAllowed = j['customAllowed'] == true,
      options = jsonRows(j['options']).map(PaymentOption.fromJson).toList(),
      orders = jsonRows(j['orders']),
      refund = j['refund'] == null ? null : jsonObject(j['refund']);
  final String id, number, status, paymentStatus, vendor, customer;
  final MoneyValue? total, paid, advance, remaining, tax, discount, charges;
  final bool enabled, customAllowed;
  final List<PaymentOption> options;
  final List<Map<String, dynamic>> orders;
  final Map<String, dynamic>? refund;
  bool captured(String? reference) =>
      reference != null &&
      orders.any((o) => o['reference'] == reference && o['status'] == 'Paid');
}

class CheckoutConfiguration {
  CheckoutConfiguration.fromJson(Map<String, dynamic> j)
    : key = jsonText(j['key']),
      orderId = jsonText(j['orderId']),
      amountMinor = _minor(j['amount']),
      currency = jsonText(j['currency']) {
    if (!RegExp(r'^rzp_(test|live)_[A-Za-z0-9]+$').hasMatch(key) ||
        !RegExp(r'^order_[A-Za-z0-9]+$').hasMatch(orderId) ||
        amountMinor < 100 ||
        currency != 'INR') {
      throw const FormatException('Invalid checkout configuration.');
    }
  }
  final String key, orderId, currency;
  final int amountMinor;
  bool get isTestMode => key.startsWith('rzp_test_');
  Map<String, Object> toSdkOptions() => {
    'key': key,
    'order_id': orderId,
    'amount': amountMinor,
    'currency': currency,
    'name': 'MarryNest',
    'description': 'Wedding and event payment',
    'theme': {'color': '#315642'},
    'retry': {'enabled': false},
  };
}

class PaymentProof {
  const PaymentProof(this.orderId, this.paymentId, this.signature);
  final String orderId, paymentId, signature;
  Map<String, Object?> toJson() => {
    'razorpay_order_id': orderId,
    'razorpay_payment_id': paymentId,
    'razorpay_signature': signature,
  };
}

class FinancialRecord {
  FinancialRecord.fromJson(Map<String, dynamic> j)
    : id = recordId(j['id']),
      reference = jsonText(j['reference']),
      bookingId = jsonText(j['bookingId']),
      booking = jsonText(j['booking']),
      status = jsonText(j['status']),
      method = jsonText(j['method']),
      currency = jsonText(j['currency']),
      amount = MoneyValue.parse(j['amount']),
      date = jsonText(j['paidAt'] ?? j['createdAt']);
  final String id,
      reference,
      bookingId,
      booking,
      status,
      method,
      currency,
      date;
  final MoneyValue? amount;
  bool get receiptAvailable => ['Success', 'Refunded'].contains(status);
}

class TransactionDetails {
  TransactionDetails.fromJson(Map<String, dynamic> j)
    : payment = FinancialRecord.fromJson(jsonObject(j['payment'])),
      transactions = jsonRows(j['transactions']),
      refunds = jsonRows(j['refunds']);
  final FinancialRecord payment;
  final List<Map<String, dynamic>> transactions, refunds;
}

class PaymentHistory {
  PaymentHistory.fromJson(Map<String, dynamic> j)
    : rows = jsonRows(j['rows']).map(FinancialRecord.fromJson).toList(),
      total = int.parse('${j['total']}'),
      page = int.parse('${j['page']}'),
      pageSize = int.parse('${j['pageSize']}');
  final List<FinancialRecord> rows;
  final int total, page, pageSize;
  bool get hasMore => page * pageSize < total;
}

enum PaymentStage {
  idle,
  creating,
  checkout,
  verifying,
  confirmed,
  unresolved,
  error,
}

class PaymentState {
  const PaymentState({this.stage = PaymentStage.idle, this.message = ''});
  final PaymentStage stage;
  final String message;
  bool get busy => [
    PaymentStage.creating,
    PaymentStage.checkout,
    PaymentStage.verifying,
  ].contains(stage);
  bool get locked => busy || stage == PaymentStage.unresolved;
}
