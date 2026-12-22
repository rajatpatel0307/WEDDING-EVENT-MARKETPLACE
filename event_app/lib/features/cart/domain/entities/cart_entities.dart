import '../../../../core/utils/money_value.dart';
import '../../../addresses/addresses.dart';

class CartLine {
  const CartLine({
    required this.id,
    required this.name,
    required this.quantity,
    this.productId = '',
    this.vendor = '',
    this.image,
    this.price,
    this.total,
    this.tax,
    this.shipping,
    this.stock,
    this.minimum,
    this.maximum,
    this.unavailable,
  });
  final String id, productId, name, vendor;
  final int quantity;
  final int? stock, minimum, maximum;
  final String? image, unavailable;
  final MoneyValue? price, total, tax, shipping;
}

class ShoppingCart {
  const ShoppingCart({
    required this.lines,
    this.subtotal,
    this.tax,
    this.shipping,
    this.total,
    this.checkoutError,
  });
  final List<CartLine> lines;
  final MoneyValue? subtotal, tax, shipping, total;
  final String? checkoutError;
  int get count => lines.fold(0, (n, line) => n + line.quantity);
  bool get canCheckout =>
      lines.isNotEmpty &&
      checkoutError == null &&
      lines.every((line) => line.unavailable == null);
}

class PurchasePreview {
  const PurchasePreview({
    required this.token,
    required this.lines,
    required this.address,
    this.subtotal,
    this.tax,
    this.shipping,
    this.discount,
    this.total,
  });
  final String token;
  final List<CartLine> lines;
  final CustomerAddress address;
  final MoneyValue? subtotal, tax, shipping, discount, total;
}
