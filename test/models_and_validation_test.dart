import 'package:flutter_test/flutter_test.dart';
import 'package:virtual_try_on_ai/features/addresses/models/address.dart';
import 'package:virtual_try_on_ai/features/admin/product_form_validation.dart';
import 'package:virtual_try_on_ai/features/cart/models/cart_item.dart';
import 'package:virtual_try_on_ai/features/orders/models/app_order.dart';
import 'package:virtual_try_on_ai/features/orders/models/order_status.dart';

void main() {
  group('CartItem docId builder', () {
    test('sanitizes spaces and special characters deterministically', () {
      final id = CartItem.buildDocId(
        'prod 123 @#',
        'XL extra',
        'Navy Blue / Red',
      );
      expect(id, 'prod-123_XL-extra_Navy-Blue-Red');
    });

    test('falls back to standard when size or color is empty', () {
      final id = CartItem.buildDocId('demo-product', '', '');
      expect(id, 'demo-product_standard_standard');
    });
  });

  group('OrderStatus enum', () {
    test('parses known keys', () {
      expect(OrderStatus.fromKey('placed'), OrderStatus.placed);
      expect(OrderStatus.fromKey('confirmed'), OrderStatus.confirmed);
      expect(OrderStatus.fromKey('shipped'), OrderStatus.shipped);
      expect(OrderStatus.fromKey('delivered'), OrderStatus.delivered);
      expect(OrderStatus.fromKey('cancelled'), OrderStatus.cancelled);
    });

    test('defaults to placed for unknown or null keys', () {
      expect(OrderStatus.fromKey(null), OrderStatus.placed);
      expect(OrderStatus.fromKey('unknown_status'), OrderStatus.placed);
    });
  });

  group('Address model', () {
    test('round trip serialization fromMap and toMap', () {
      final map = {
        'id': 'addr-1',
        'name': 'Rahul Sharma',
        'phone': '9876543210',
        'line1': 'Flat 402, Green Valley',
        'line2': 'Near Metro Station',
        'city': 'Mumbai',
        'state': 'Maharashtra',
        'pincode': '400001',
        'isDefault': true,
      };

      final address = Address.fromMap('addr-1', map);
      expect(address.name, 'Rahul Sharma');
      expect(address.phone, '9876543210');
      expect(address.city, 'Mumbai');
      expect(address.isDefault, isTrue);

      final serialized = address.toMap();
      expect(serialized['name'], 'Rahul Sharma');
      expect(serialized['pincode'], '400001');
      expect(serialized['isDefault'], isTrue);
    });
  });

  group('AppOrder model', () {
    test('round trip serialization fromMap and toMap', () {
      final orderMap = {
        'id': 'order-101',
        'uid': 'user-456',
        'items': [
          {
            'productId': 'prod-1',
            'name': 'Street Tee',
            'price': 799,
            'size': 'M',
            'color': 'Black',
            'qty': 2,
            'imageUrl':
                'https://res.cloudinary.com/swffcbyf/image/upload/v1/tee.jpg',
          },
        ],
        'address': {
          'name': 'Rahul',
          'phone': '9876543210',
          'line1': 'B-12, Sector 5',
          'city': 'Noida',
          'state': 'UP',
          'pincode': '201301',
        },
        'subtotal': 1598,
        'shipping': 0,
        'total': 1598,
        'paymentMethod': 'cod',
        'status': 'placed',
      };

      final order = AppOrder.fromMap('order-101', orderMap);
      expect(order.id, 'order-101');
      expect(order.uid, 'user-456');
      expect(order.items.length, 1);
      expect(order.items.first.qty, 2);
      expect(order.status, OrderStatus.placed);
      expect(order.total, 1598);

      final serialized = order.toMap();
      expect(serialized['status'], 'placed');
      expect(serialized['total'], 1598);
      expect((serialized['items'] as List).length, 1);
    });
  });

  group('Extended validateProductFields', () {
    test('rejects MRP less than price', () {
      final err = validateProductFields(
        name: 'Cool Jacket',
        price: '2000',
        description: 'Warm jacket',
        imageUrl: '',
        rating: '4.5',
        reviewCount: '10',
        mrp: '1500', // Less than price
      );
      expect(err, contains('MRP cannot be less than the selling price'));
    });

    test('rejects discount percent greater than 90', () {
      final err = validateProductFields(
        name: 'Cool Jacket',
        price: '2000',
        description: 'Warm jacket',
        imageUrl: '',
        rating: '4.5',
        reviewCount: '10',
        discountPercent: '95',
      );
      expect(err, contains('between 0 and 90'));
    });

    test('rejects more than 12 sizes', () {
      final err = validateProductFields(
        name: 'Cool Jacket',
        price: '2000',
        description: 'Warm jacket',
        imageUrl: '',
        rating: '4.5',
        reviewCount: '10',
        sizes: List.generate(13, (i) => 'S$i'),
      );
      expect(err, contains('12 sizes'));
    });

    test('accepts valid extended fields', () {
      final err = validateProductFields(
        name: 'Cool Jacket',
        price: '1999',
        description: 'Warm stylish jacket',
        imageUrl: 'https://example.com/jacket.jpg',
        rating: '4.5',
        reviewCount: '10',
        mrp: '2999',
        discountPercent: '33',
        brand: 'Smart Wear',
        sizes: ['S', 'M', 'L'],
        colors: ['Black', 'Navy'],
        tags: ['winter', 'jacket'],
        tryOnImageUrl: 'https://example.com/flatlay.jpg',
      );
      expect(err, isNull);
    });
  });
}
