import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:virtual_try_on_ai/features/addresses/models/address.dart';
import 'package:virtual_try_on_ai/features/addresses/repositories/address_repository.dart';
import 'package:virtual_try_on_ai/features/cart/models/cart_item.dart';
import 'package:virtual_try_on_ai/features/cart/repositories/cart_repository.dart';
import 'package:virtual_try_on_ai/features/orders/models/app_order.dart';
import 'package:virtual_try_on_ai/features/orders/models/order_item.dart';
import 'package:virtual_try_on_ai/features/orders/models/order_status.dart';
import 'package:virtual_try_on_ai/features/orders/repositories/order_repository.dart';
import 'package:virtual_try_on_ai/features/wishlist/repositories/wishlist_repository.dart';

void main() {
  group('CartRepository tests with FakeFirebaseFirestore', () {
    late FakeFirebaseFirestore fakeFirestore;
    late CartRepository repo;
    const uid = 'test-customer-1';

    setUp(() {
      fakeFirestore = FakeFirebaseFirestore();
      repo = CartRepository(firestore: fakeFirestore);
    });

    test('add creates new cart item and increments existing variant', () async {
      await repo.add(
        uid: uid,
        productId: 'prod-1',
        size: 'M',
        color: 'Black',
        qty: 2,
      );

      final items1 = await repo.watch(uid).first;
      expect(items1.length, 1);
      expect(items1.first.productId, 'prod-1');
      expect(items1.first.size, 'M');
      expect(items1.first.color, 'Black');
      expect(items1.first.qty, 2);

      // Adding the same variant again increments qty
      await repo.add(
        uid: uid,
        productId: 'prod-1',
        size: 'M',
        color: 'Black',
        qty: 3,
      );

      final items2 = await repo.watch(uid).first;
      expect(items2.length, 1);
      expect(items2.first.qty, 5);
    });

    test('setQty clamps between 1 and 10, or deletes when qty is 0', () async {
      await repo.add(
        uid: uid,
        productId: 'prod-2',
        size: 'L',
        color: 'White',
        qty: 2,
      );

      final docId = CartItem.buildDocId('prod-2', 'L', 'White');

      // Clamps upper to 10
      await repo.setQty(uid: uid, cartItemId: docId, qty: 15);
      final itemsAfterClamp = await repo.watch(uid).first;
      expect(itemsAfterClamp.first.qty, 10);

      // Setting to 0 removes the item
      await repo.setQty(uid: uid, cartItemId: docId, qty: 0);
      final itemsAfterZero = await repo.watch(uid).first;
      expect(itemsAfterZero, isEmpty);
    });

    test(
      'changeSize transfers variant and merges if target size exists',
      () async {
        await repo.add(
          uid: uid,
          productId: 'prod-3',
          size: 'S',
          color: 'Blue',
          qty: 2,
        );
        await repo.add(
          uid: uid,
          productId: 'prod-3',
          size: 'M',
          color: 'Blue',
          qty: 3,
        );

        final oldItem = CartItem(
          id: CartItem.buildDocId('prod-3', 'S', 'Blue'),
          productId: 'prod-3',
          size: 'S',
          color: 'Blue',
          qty: 2,
        );

        // Changing S to M should merge 2 + 3 = 5 into M, deleting S
        await repo.changeSize(uid: uid, item: oldItem, newSize: 'M');

        final items = await repo.watch(uid).first;
        expect(items.length, 1);
        expect(items.first.size, 'M');
        expect(items.first.qty, 5);
      },
    );

    test('clear removes all items for user', () async {
      await repo.add(uid: uid, productId: 'p1', size: 'S', color: 'A', qty: 1);
      await repo.add(uid: uid, productId: 'p2', size: 'M', color: 'B', qty: 1);

      expect((await repo.watch(uid).first).length, 2);

      await repo.clear(uid: uid);
      expect((await repo.watch(uid).first), isEmpty);
    });
  });

  group('WishlistRepository tests with FakeFirebaseFirestore', () {
    late FakeFirebaseFirestore fakeFirestore;
    late WishlistRepository repo;
    const uid = 'test-customer-2';

    setUp(() {
      fakeFirestore = FakeFirebaseFirestore();
      repo = WishlistRepository(firestore: fakeFirestore);
    });

    test('toggle adds when absent and removes when present', () async {
      // Initially empty
      final initialIds = await repo.watchIds(uid).first;
      expect(initialIds, isEmpty);

      // Toggle ON
      final added = await repo.toggle(uid: uid, productId: 'prod-100');
      expect(added, isTrue);
      final idsAfterAdd = await repo.watchIds(uid).first;
      expect(idsAfterAdd.contains('prod-100'), isTrue);

      // Toggle OFF
      final removed = await repo.toggle(uid: uid, productId: 'prod-100');
      expect(removed, isFalse);
      final idsAfterRemove = await repo.watchIds(uid).first;
      expect(idsAfterRemove.contains('prod-100'), isFalse);
    });
  });

  group('AddressRepository tests with FakeFirebaseFirestore', () {
    late FakeFirebaseFirestore fakeFirestore;
    late AddressRepository repo;
    const uid = 'test-customer-3';

    setUp(() {
      fakeFirestore = FakeFirebaseFirestore();
      repo = AddressRepository(firestore: fakeFirestore);
    });

    test(
      'default address switching enforces only one default address in batch',
      () async {
        final addr1 = Address(
          id: 'addr-1',
          name: 'Home',
          phone: '9999999999',
          line1: '123 Main St',
          city: 'Delhi',
          state: 'Delhi',
          pincode: '110001',
          isDefault: true,
        );

        final addr2 = Address(
          id: 'addr-2',
          name: 'Office',
          phone: '9999999999',
          line1: '456 Business Park',
          city: 'Delhi',
          state: 'Delhi',
          pincode: '110002',
          isDefault: true, // Should become the new only default
        );

        await repo.save(uid: uid, address: addr1);
        final list1 = await repo.watch(uid).first;
        expect(list1.length, 1);
        expect(list1.first.isDefault, isTrue);

        await repo.save(uid: uid, address: addr2);
        final list2 = await repo.watch(uid).first;
        expect(list2.length, 2);

        final defaultAddresses = list2.where((a) => a.isDefault).toList();
        expect(defaultAddresses.length, 1);
        expect(defaultAddresses.first.id, 'addr-2');

        // Now switch default back to addr-1 via setDefault
        await repo.setDefault(uid: uid, addressId: 'addr-1');
        final list3 = await repo.watch(uid).first;
        final newDefault = list3.firstWhere((a) => a.isDefault);
        expect(newDefault.id, 'addr-1');
      },
    );
  });

  group('OrderRepository tests with FakeFirebaseFirestore', () {
    late FakeFirebaseFirestore fakeFirestore;
    late OrderRepository repo;
    const uid = 'test-customer-4';

    setUp(() {
      fakeFirestore = FakeFirebaseFirestore();
      repo = OrderRepository(firestore: fakeFirestore);
    });

    test('cancel cancels order only while placed', () async {
      final order = AppOrder(
        id: 'order-1',
        uid: uid,
        items: [
          const OrderItem(
            productId: 'prod-1',
            name: 'Tee',
            price: 500,
            size: 'M',
            color: 'Black',
            qty: 1,
            imageUrl: '',
          ),
        ],
        address: const {'name': 'Test', 'pincode': '110001'},
        subtotal: 500,
        shipping: 0,
        total: 500,
        paymentMethod: 'cod',
        status: OrderStatus.placed,
      );

      await fakeFirestore.collection('orders').doc(order.id).set(order.toMap());

      await repo.cancel('order-1');
      await fakeFirestore.collection('orders').doc('order-1').get();
      final updated = await repo.watchOne('order-1').first;
      expect(updated?.status, OrderStatus.cancelled);

      // Cancelling an already cancelled order should fail
      expect(() => repo.cancel('order-1'), throwsStateError);
    });

    test(
      'confirming placed order decrements stockBySize in transaction',
      () async {
        // Seed product with stock
        await fakeFirestore.collection('products').doc('p-shirt').set({
          'name': 'Casual Shirt',
          'price': 1200,
          'category': 'shirts',
          'description': 'A shirt',
          'imageUrl': '',
          'rating': 4.5,
          'reviewCount': 5,
          'isActive': true,
          'isDemoData': false,
          'cloudinaryPublicId': '',
          'createdAt': Timestamp.now(),
          'updatedAt': Timestamp.now(),
          'stockBySize': {'M': 5, 'L': 2},
        });

        // Create placed order for 2 M shirts
        final order = AppOrder(
          id: 'order-2',
          uid: uid,
          items: [
            const OrderItem(
              productId: 'p-shirt',
              name: 'Casual Shirt',
              price: 1200,
              size: 'M',
              color: 'Blue',
              qty: 2,
              imageUrl: '',
            ),
          ],
          address: const {'name': 'Test', 'pincode': '110001'},
          subtotal: 2400,
          shipping: 0,
          total: 2400,
          paymentMethod: 'cod',
          status: OrderStatus.placed,
        );

        await fakeFirestore
            .collection('orders')
            .doc(order.id)
            .set(order.toMap());

        // Admin confirms the order
        await repo.updateStatus('order-2', OrderStatus.confirmed);
        await fakeFirestore.collection('orders').doc('order-2').get();

        // Verify order status updated
        final updatedOrder = await repo.watchOne('order-2').first;
        expect(updatedOrder?.status, OrderStatus.confirmed);

        // Verify product stock decremented: 5 - 2 = 3
        final productDoc = await fakeFirestore
            .collection('products')
            .doc('p-shirt')
            .get();
        final stock = productDoc.data()?['stockBySize'] as Map?;
        expect(stock?['M'], 3);
        expect(stock?['L'], 2);
      },
    );

    test(
      'confirming fails with clear error when stock is insufficient',
      () async {
        await fakeFirestore.collection('products').doc('p-limited').set({
          'name': 'Limited Pants',
          'price': 1500,
          'category': 'jeans',
          'description': 'Jeans',
          'imageUrl': '',
          'rating': 4.0,
          'reviewCount': 1,
          'isActive': true,
          'isDemoData': false,
          'cloudinaryPublicId': '',
          'createdAt': Timestamp.now(),
          'updatedAt': Timestamp.now(),
          'stockBySize': {'32': 1}, // Only 1 in stock
        });

        final order = AppOrder(
          id: 'order-short',
          uid: uid,
          items: [
            const OrderItem(
              productId: 'p-limited',
              name: 'Limited Pants',
              price: 1500,
              size: '32',
              color: 'Black',
              qty: 3, // Requesting 3
              imageUrl: '',
            ),
          ],
          address: const {'name': 'Test', 'pincode': '110001'},
          subtotal: 4500,
          shipping: 0,
          total: 4500,
          paymentMethod: 'cod',
          status: OrderStatus.placed,
        );

        await fakeFirestore
            .collection('orders')
            .doc(order.id)
            .set(order.toMap());

        // Attempting to confirm should throw StateError with stock message
        expect(
          () => repo.updateStatus('order-short', OrderStatus.confirmed),
          throwsA(
            isA<StateError>().having(
              (e) => e.message,
              'message',
              contains('Insufficient stock for "Limited Pants" (Size: 32)'),
            ),
          ),
        );
      },
    );
  });
}
