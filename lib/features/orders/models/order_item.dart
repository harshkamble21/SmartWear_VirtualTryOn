class OrderItem {
  const OrderItem({
    required this.productId,
    required this.name,
    required this.price,
    required this.size,
    required this.color,
    required this.qty,
    required this.imageUrl,
  });

  final String productId;
  final String name;
  final num price;
  final String size;
  final String color;
  final int qty;
  final String imageUrl;

  factory OrderItem.fromMap(Map<String, dynamic> data) {
    return OrderItem(
      productId: data['productId'] as String? ?? '',
      name: data['name'] as String? ?? '',
      price: data['price'] as num? ?? 0,
      size: data['size'] as String? ?? '',
      color: data['color'] as String? ?? '',
      qty: (data['qty'] as num?)?.toInt() ?? 1,
      imageUrl: data['imageUrl'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'productId': productId,
      'name': name,
      'price': price,
      'size': size,
      'color': color,
      'qty': qty,
      'imageUrl': imageUrl,
    };
  }

  OrderItem copyWith({
    String? productId,
    String? name,
    num? price,
    String? size,
    String? color,
    int? qty,
    String? imageUrl,
  }) {
    return OrderItem(
      productId: productId ?? this.productId,
      name: name ?? this.name,
      price: price ?? this.price,
      size: size ?? this.size,
      color: color ?? this.color,
      qty: qty ?? this.qty,
      imageUrl: imageUrl ?? this.imageUrl,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OrderItem &&
          runtimeType == other.runtimeType &&
          productId == other.productId &&
          name == other.name &&
          price == other.price &&
          size == other.size &&
          color == other.color &&
          qty == other.qty &&
          imageUrl == other.imageUrl;

  @override
  int get hashCode =>
      productId.hashCode ^
      name.hashCode ^
      price.hashCode ^
      size.hashCode ^
      color.hashCode ^
      qty.hashCode ^
      imageUrl.hashCode;
}
