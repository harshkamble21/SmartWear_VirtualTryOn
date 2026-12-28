import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:virtual_try_on_ai/features/orders/models/order_item.dart';
import 'package:virtual_try_on_ai/features/orders/models/order_status.dart';

class AppOrder {
  const AppOrder({
    required this.id,
    required this.uid,
    required this.items,
    required this.address,
    required this.subtotal,
    required this.shipping,
    required this.total,
    required this.paymentMethod,
    required this.status,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String uid;
  final List<OrderItem> items;
  final Map<String, dynamic> address;
  final num subtotal;
  final num shipping;
  final num total;
  final String paymentMethod;
  final OrderStatus status;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory AppOrder.fromMap(String id, Map<String, dynamic> data) {
    DateTime? parsedCreatedAt;
    final created = data['createdAt'];
    if (created is Timestamp) {
      parsedCreatedAt = created.toDate();
    } else if (created is String) {
      parsedCreatedAt = DateTime.tryParse(created);
    }

    DateTime? parsedUpdatedAt;
    final updated = data['updatedAt'];
    if (updated is Timestamp) {
      parsedUpdatedAt = updated.toDate();
    } else if (updated is String) {
      parsedUpdatedAt = DateTime.tryParse(updated);
    }

    final rawItems = data['items'] as List? ?? const [];
    final itemsList = rawItems
        .map(
          (item) => OrderItem.fromMap(Map<String, dynamic>.from(item as Map)),
        )
        .toList();

    return AppOrder(
      id: id,
      uid: data['uid'] as String? ?? '',
      items: itemsList,
      address: Map<String, dynamic>.from(data['address'] as Map? ?? const {}),
      subtotal: data['subtotal'] as num? ?? 0,
      shipping: data['shipping'] as num? ?? 0,
      total: data['total'] as num? ?? 0,
      paymentMethod: data['paymentMethod'] as String? ?? 'cod',
      status: OrderStatus.fromKey(data['status'] as String?),
      createdAt: parsedCreatedAt,
      updatedAt: parsedUpdatedAt,
    );
  }

  Map<String, dynamic> toMap({Object? createdAtValue, Object? updatedAtValue}) {
    return {
      'id': id,
      'uid': uid,
      'items': items.map((e) => e.toMap()).toList(),
      'address': address,
      'subtotal': subtotal,
      'shipping': shipping,
      'total': total,
      'paymentMethod': paymentMethod,
      'status': status.key,
      'createdAt':
          createdAtValue ??
          (createdAt != null
              ? Timestamp.fromDate(createdAt!)
              : FieldValue.serverTimestamp()),
      'updatedAt':
          updatedAtValue ??
          (updatedAt != null
              ? Timestamp.fromDate(updatedAt!)
              : FieldValue.serverTimestamp()),
    };
  }

  AppOrder copyWith({
    String? id,
    String? uid,
    List<OrderItem>? items,
    Map<String, dynamic>? address,
    num? subtotal,
    num? shipping,
    num? total,
    String? paymentMethod,
    OrderStatus? status,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return AppOrder(
      id: id ?? this.id,
      uid: uid ?? this.uid,
      items: items ?? this.items,
      address: address ?? this.address,
      subtotal: subtotal ?? this.subtotal,
      shipping: shipping ?? this.shipping,
      total: total ?? this.total,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppOrder &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          uid == other.uid &&
          subtotal == other.subtotal &&
          shipping == other.shipping &&
          total == other.total &&
          paymentMethod == other.paymentMethod &&
          status == other.status &&
          createdAt == other.createdAt &&
          updatedAt == other.updatedAt;

  @override
  int get hashCode =>
      id.hashCode ^
      uid.hashCode ^
      subtotal.hashCode ^
      shipping.hashCode ^
      total.hashCode ^
      paymentMethod.hashCode ^
      status.hashCode ^
      createdAt.hashCode ^
      updatedAt.hashCode;
}
