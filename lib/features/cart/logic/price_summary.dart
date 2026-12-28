import 'package:virtual_try_on_ai/core/config/shop_config.dart';
import 'package:virtual_try_on_ai/features/cart/models/cart_line.dart';
import 'package:virtual_try_on_ai/features/orders/models/order_status.dart';

class PriceSummary {
  const PriceSummary({
    required this.itemCount,
    required this.mrpTotal,
    required this.subtotal,
    required this.discountTotal,
    required this.shipping,
    required this.total,
    required this.amountToFreeShipping,
  });
  final int itemCount;
  final num mrpTotal;
  final num subtotal;
  final num discountTotal;
  final num shipping;
  final num total;
  final num amountToFreeShipping;
}

PriceSummary buildPriceSummary(List<CartLine> lines) {
  final available = lines.where(
    (line) => line.isProductAvailable && line.isStockAvailable,
  );
  final itemCount = available.fold(0, (sum, line) => sum + line.item.qty);
  final subtotal = available.fold<num>(0, (sum, line) => sum + line.totalPrice);
  final mrpTotal = available.fold<num>(
    0,
    (sum, line) => sum + (line.mrp ?? line.unitPrice) * line.item.qty,
  );
  final shipping = subtotal >= ShopConfig.freeShippingThreshold || subtotal == 0
      ? 0
      : ShopConfig.shippingFee;
  return PriceSummary(
    itemCount: itemCount,
    mrpTotal: mrpTotal,
    subtotal: subtotal,
    discountTotal: mrpTotal - subtotal,
    shipping: shipping,
    total: subtotal + shipping,
    amountToFreeShipping: subtotal >= ShopConfig.freeShippingThreshold
        ? 0
        : ShopConfig.freeShippingThreshold - subtotal,
  );
}

enum StockProblemType {
  productMissing,
  inactive,
  sizeUnavailable,
  insufficientStock,
}

class StockProblem {
  const StockProblem({required this.type, required this.line, this.available});
  final StockProblemType type;
  final CartLine line;
  final int? available;
}

List<StockProblem> validateStock(List<CartLine> lines) {
  final problems = <StockProblem>[];
  for (final line in lines) {
    final product = line.product;
    if (product == null) {
      problems.add(
        StockProblem(type: StockProblemType.productMissing, line: line),
      );
    } else if (!product.isActive) {
      problems.add(StockProblem(type: StockProblemType.inactive, line: line));
    } else if (product.sizes.isNotEmpty &&
        !product.sizes.contains(line.item.size)) {
      problems.add(
        StockProblem(
          type: StockProblemType.sizeUnavailable,
          line: line,
          available: 0,
        ),
      );
    } else if (product.stockBySize.isNotEmpty &&
        product.stockFor(line.item.size) < line.item.qty) {
      problems.add(
        StockProblem(
          type: StockProblemType.insufficientStock,
          line: line,
          available: product.stockFor(line.item.size),
        ),
      );
    }
  }
  return problems;
}

class OrderTimelineStep {
  const OrderTimelineStep(
    this.status, {
    required this.done,
    required this.current,
  });
  final OrderStatus status;
  final bool done;
  final bool current;
}

List<OrderTimelineStep> orderStatusTimeline(OrderStatus status) {
  if (status == OrderStatus.cancelled) {
    return const [
      OrderTimelineStep(OrderStatus.cancelled, done: true, current: true),
    ];
  }
  const steps = [
    OrderStatus.placed,
    OrderStatus.confirmed,
    OrderStatus.shipped,
    OrderStatus.delivered,
  ];
  final index = steps.indexOf(status);
  return [
    for (var i = 0; i < steps.length; i++)
      OrderTimelineStep(steps[i], done: i < index, current: i == index),
  ];
}

String shortOrderCode(String id) => id.length <= 6
    ? id.toUpperCase()
    : id.substring(id.length - 6).toUpperCase();
