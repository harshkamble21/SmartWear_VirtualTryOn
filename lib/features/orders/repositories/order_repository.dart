import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:virtual_try_on_ai/core/config/firebase_setup.dart';
import 'package:virtual_try_on_ai/features/auth/auth_repository.dart';
import 'package:virtual_try_on_ai/features/catalog/repositories/product_repository.dart';
import 'package:virtual_try_on_ai/features/catalog/models/product.dart';
import 'package:virtual_try_on_ai/features/addresses/models/address.dart';
import 'package:virtual_try_on_ai/features/cart/logic/price_summary.dart';
import 'package:virtual_try_on_ai/features/cart/models/cart_item.dart';
import 'package:virtual_try_on_ai/features/cart/models/cart_line.dart';
import 'package:virtual_try_on_ai/features/orders/models/order_item.dart';
import 'package:virtual_try_on_ai/features/orders/models/app_order.dart';
import 'package:virtual_try_on_ai/features/orders/models/order_status.dart';

final orderRepositoryProvider = Provider<OrderRepository>((ref) {
  return OrderRepository(
    firestore: FirebaseFirestore.instance,
    currentUid: () => ref.read(firebaseAuthProvider).currentUser?.uid,
  );
});

final myOrdersProvider = StreamProvider<List<AppOrder>>((ref) {
  if (!ref.watch(firebaseReadyProvider)) return Stream.value(const []);
  final session = ref.watch(authSessionProvider).value;
  if (session == null || session.uid.isEmpty) return Stream.value(const []);
  return ref.watch(orderRepositoryProvider).watchMine(session.uid);
});

final adminOrdersProvider = StreamProvider<List<AppOrder>>((ref) {
  if (!ref.watch(firebaseReadyProvider)) return Stream.value(const []);
  final session = ref.watch(authSessionProvider).value;
  if (session == null || !session.isAdmin) return Stream.value(const []);
  final isAdmin = ref.watch(adminAccessProvider).value ?? false;
  if (!isAdmin) return Stream.value(const []);
  return ref.watch(orderRepositoryProvider).watchAll();
});

List<AppOrder> filterAdminOrders(List<AppOrder> orders, OrderStatus? status) {
  if (status == null) return orders;
  return orders.where((order) => order.status == status).toList();
}

class NotSignedInException implements Exception {}

class EmptyCartException implements Exception {}

class OrderPlacementException implements Exception {
  const OrderPlacementException(this.message);
  final String message;
}

class OrderStockException implements Exception {
  const OrderStockException(this.problems);
  final List<StockProblem> problems;
}

final orderPlacementIdProvider =
    NotifierProvider<OrderPlacementIdNotifier, String?>(
      OrderPlacementIdNotifier.new,
    );

class OrderPlacementIdNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void setId(String id) => state = id;
}

class OrderRepository {
  OrderRepository({required this.firestore, this.currentUid});

  final FirebaseFirestore firestore;
  final String? Function()? currentUid;

  CollectionReference<Map<String, dynamic>> get _orders =>
      firestore.collection('orders');

  CollectionReference<Map<String, dynamic>> get _products =>
      firestore.collection('products');

  Future<String> placeOrder({
    required String uid,
    required Address address,
    required String paymentMethod,
    String? orderId,
  }) async {
    final liveUid = currentUid == null ? uid : currentUid!();
    if (liveUid == null || liveUid.isEmpty || liveUid != uid) {
      throw NotSignedInException();
    }
    if (!{'cod', 'online_demo'}.contains(paymentMethod)) {
      throw const OrderPlacementException('Unsupported payment method.');
    }
    final id = orderId ?? _orders.doc().id;
    final orderRef = _orders.doc(id);
    final cart = firestore.collection('users').doc(uid).collection('cart');
    try {
      final cartSnapshot = await cart.get();
      await firestore.runTransaction((transaction) async {
        final existing = await transaction.get(orderRef);
        if (existing.exists) return;
        if (cartSnapshot.docs.isEmpty) throw EmptyCartException();
        final productSnapshots =
            <String, DocumentSnapshot<Map<String, dynamic>>>{};
        for (final doc in cartSnapshot.docs) {
          final item = CartItem.fromMap(doc.id, doc.data());
          productSnapshots[item.productId] = await transaction.get(
            _products.doc(item.productId),
          );
        }
        final lines = <CartLine>[];
        for (final doc in cartSnapshot.docs) {
          final item = CartItem.fromMap(doc.id, doc.data());
          final snapshot = productSnapshots[item.productId]!;
          final product = snapshot.exists && snapshot.data() != null
              ? Product.fromMap(id: snapshot.id, data: snapshot.data()!)
              : null;
          lines.add(CartLine(item: item, product: product));
        }
        final problems = validateStock(lines);
        if (problems.isNotEmpty) throw OrderStockException(problems);
        final summary = buildPriceSummary(lines);
        final items = lines.map((line) {
          final product = line.product!;
          return OrderItem(
            productId: product.id,
            name: product.name,
            price: product.price,
            size: line.item.size,
            color: line.item.color,
            qty: line.item.qty,
            imageUrl: product.imageUrl,
          );
        }).toList();
        final order = AppOrder(
          id: id,
          uid: uid,
          items: items,
          address: address.toMap(),
          subtotal: summary.subtotal,
          shipping: summary.shipping,
          total: summary.total,
          paymentMethod: paymentMethod,
          status: OrderStatus.placed,
        );
        transaction.set(orderRef, order.toMap());
        for (final doc in cartSnapshot.docs) {
          transaction.delete(doc.reference);
        }
      });
      return id;
    } on OrderStockException {
      rethrow;
    } on EmptyCartException {
      rethrow;
    } on FirebaseException catch (error) {
      throw OrderPlacementException(
        error.message ?? 'Could not place the order.',
      );
    } catch (error) {
      if (error is OrderPlacementException) rethrow;
      throw OrderPlacementException('Could not place the order.');
    }
  }

  Stream<List<AppOrder>> watchMine(String uid) {
    return _orders.where('uid', isEqualTo: uid).snapshots().map((snapshot) {
      final list = snapshot.docs
          .map((doc) => AppOrder.fromMap(doc.id, doc.data()))
          .toList();
      list.sort((a, b) {
        final aTime = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bTime = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bTime.compareTo(aTime);
      });
      return list;
    });
  }

  Stream<AppOrder?> watchOne(String id) {
    return _orders.doc(id).snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) return null;
      return AppOrder.fromMap(doc.id, doc.data()!);
    });
  }

  Stream<List<AppOrder>> watchAll() {
    return _orders.snapshots().map((snapshot) {
      final list = snapshot.docs
          .map((doc) => AppOrder.fromMap(doc.id, doc.data()))
          .toList();
      list.sort((a, b) {
        final aTime = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bTime = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bTime.compareTo(aTime);
      });
      return list;
    });
  }

  /// Cancels an order. Customer can only cancel while status is [OrderStatus.placed].
  Future<void> cancel(String id) async {
    final docRef = _orders.doc(id);
    await firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(docRef);
      if (!snapshot.exists) {
        throw StateError('Order does not exist.');
      }
      final currentStatus = snapshot.data()?['status'] as String?;
      if (currentStatus != OrderStatus.placed.key) {
        throw StateError(
          'Only orders in Placed status can be cancelled. Current status: $currentStatus',
        );
      }
      transaction.update(docRef, {
        'status': OrderStatus.cancelled.key,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  /// Updates order status (Admin operation).
  /// When transitioning from [OrderStatus.placed] to [OrderStatus.confirmed],
  /// executes a Firestore transaction that checks and decrements [stockBySize] for each item.
  Future<void> updateStatus(String id, OrderStatus status) async {
    final orderRef = _orders.doc(id);

    if (status == OrderStatus.confirmed) {
      await firestore.runTransaction((transaction) async {
        final orderSnap = await transaction.get(orderRef);
        if (!orderSnap.exists) {
          throw StateError('Order $id does not exist.');
        }

        final currentStatus = orderSnap.data()?['status'] as String?;
        if (currentStatus == OrderStatus.placed.key) {
          final itemsRaw = orderSnap.data()?['items'] as List? ?? const [];

          // Pre-fetch all product documents inside transaction
          final productSnapshots =
              <String, DocumentSnapshot<Map<String, dynamic>>>{};
          for (final item in itemsRaw) {
            final productId = (item as Map)['productId'] as String?;
            if (productId != null && !productSnapshots.containsKey(productId)) {
              final pRef = _products.doc(productId);
              productSnapshots[productId] = await transaction.get(pRef);
            }
          }

          // Verify stock and prepare updates
          final updatedProductMaps = <String, Map<String, int>>{};
          for (final item in itemsRaw) {
            final itemMap = item as Map;
            final productId = itemMap['productId'] as String? ?? '';
            final size = itemMap['size'] as String? ?? '';
            final qty = (itemMap['qty'] as num?)?.toInt() ?? 1;
            final name = itemMap['name'] as String? ?? 'Item';

            final pSnap = productSnapshots[productId];
            if (pSnap == null || !pSnap.exists) {
              throw StateError(
                'Product "$name" ($productId) no longer exists.',
              );
            }

            final currentStockMap =
                updatedProductMaps[productId] ??
                Map<String, int>.from(
                  (pSnap.data()?['stockBySize'] as Map?)?.map(
                        (k, v) => MapEntry(k.toString(), (v as num).toInt()),
                      ) ??
                      const {},
                );

            if (currentStockMap.isNotEmpty && size.isNotEmpty) {
              final currentStock = currentStockMap[size] ?? 0;
              if (currentStock < qty) {
                throw StateError(
                  'Insufficient stock for "$name" (Size: $size). Available: $currentStock, Ordered: $qty.',
                );
              }
              currentStockMap[size] = currentStock - qty;
              updatedProductMaps[productId] = currentStockMap;
            }
          }

          // Apply stock updates
          for (final entry in updatedProductMaps.entries) {
            transaction.update(_products.doc(entry.key), {
              'stockBySize': entry.value,
              'updatedAt': FieldValue.serverTimestamp(),
            });
          }
        }

        transaction.update(orderRef, {
          'status': status.key,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });
    } else {
      await orderRef.update({
        'status': status.key,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
  }
}
