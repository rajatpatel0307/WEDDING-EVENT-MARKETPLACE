import '../../../../core/utils/money_value.dart';
import '../../../addresses/addresses.dart';
import '../../../bookings/bookings.dart';

class OrderSummary {
  const OrderSummary({
    required this.id,
    required this.number,
    required this.status,
    required this.paymentStatus,
    this.createdAt,
    this.total,
    this.name = '',
    this.items = '',
    this.vendor = '',
    this.image,
    this.quantity,
    this.lineCount,
    this.statusUpdatedAt,
  });
  final String id, number, status, paymentStatus;
  final String? createdAt;
  final MoneyValue? total;
  final String name, items, vendor;
  final String? image, statusUpdatedAt;
  final int? quantity, lineCount;
}

class OrderLine {
  const OrderLine({
    required this.id,
    required this.name,
    required this.quantity,
    required this.status,
    this.vendor = '',
    this.image,
    this.serviceId,
    this.price,
    this.total,
    this.tax,
    this.shipping,
  });
  final String id, name, status, vendor;
  final String? image, serviceId;
  final int quantity;
  final MoneyValue? price, total, tax, shipping;
}

class OrderDetails {
  const OrderDetails({
    required this.summary,
    required this.address,
    required this.lines,
    required this.history,
    this.subtotal,
    this.tax,
    this.shipping,
    this.discount,
    this.invoiceAvailable = false,
    this.invoiceNumber,
  });
  final OrderSummary summary;
  final CustomerAddress address;
  final List<OrderLine> lines;
  final List<RecordHistory> history;
  final MoneyValue? subtotal, tax, shipping, discount;
  final bool invoiceAvailable;
  final String? invoiceNumber;
}

const orderStatuses = [
  'Pending',
  'Processing',
  'Shipped',
  'OutForDelivery',
  'Delivered',
  'Cancelled',
];
