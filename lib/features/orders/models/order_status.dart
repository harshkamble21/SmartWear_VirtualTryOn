enum OrderStatus {
  placed('placed', 'Placed'),
  confirmed('confirmed', 'Confirmed'),
  shipped('shipped', 'Shipped'),
  delivered('delivered', 'Delivered'),
  cancelled('cancelled', 'Cancelled');

  const OrderStatus(this.key, this.label);

  final String key;
  final String label;

  static OrderStatus fromKey(String? key) {
    if (key == null) return OrderStatus.placed;
    for (final status in OrderStatus.values) {
      if (status.key == key) return status;
    }
    return OrderStatus.placed;
  }
}
