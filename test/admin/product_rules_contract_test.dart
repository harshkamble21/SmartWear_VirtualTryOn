import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:virtual_try_on_ai/features/admin/logic/demo_product_factory.dart';

// Mirrors validProduct() in firebase/firestore.rules: lines 7-255.
const allowedProductKeys = <String>{
  'name',
  'price',
  'category',
  'description',
  'imageUrl',
  'rating',
  'reviewCount',
  'isActive',
  'isDemoData',
  'cloudinaryPublicId',
  'createdAt',
  'updatedAt',
  'images',
  'mrp',
  'discountPercent',
  'sizes',
  'stockBySize',
  'colors',
  'brand',
  'tags',
  'isFeatured',
  'tryOnImageUrl',
  'tryOnPublicId',
  'tryOnEnabled',
  'tryOnCategory',
  'tryOnGarmentPhotoType',
  'tryOnSteps',
  'gender',
  'subCategory',
  'sku',
  'material',
  'fabricCare',
  'fit',
  'pattern',
  'sleeveLength',
  'neckType',
  'occasion',
  'highlights',
  'specifications',
  'countryOfOrigin',
  'returnDays',
  'codAvailable',
  'deliveryMinDays',
  'deliveryMaxDays',
  'offers',
  'reviewsSample',
};

void main() {
  test('editor product map satisfies the deployed product rule contract', () {
    final product = DemoProductFactory.generate(count: 1, seed: 7).single;
    final createdAt = FieldValue.serverTimestamp();
    final updatedAt = FieldValue.serverTimestamp();
    final data = product.toFirestore(
      createdAt: createdAt,
      updatedAt: updatedAt,
    );

    expect(data.keys.toSet().difference(allowedProductKeys), isEmpty);
    for (final key in [
      'name',
      'price',
      'category',
      'description',
      'imageUrl',
      'rating',
      'reviewCount',
      'isActive',
      'isDemoData',
      'cloudinaryPublicId',
      'createdAt',
      'updatedAt',
    ]) {
      expect(data, contains(key), reason: 'required key: $key');
    }

    expect(
      data['category'],
      isIn([
        'tshirts',
        'shirts',
        'jeans',
        'trousers',
        'dresses',
        'hoodies',
        'jackets',
        'cargo-pants',
      ]),
    );
    expect(data['reviewCount'], isA<int>());
    expect(data['rating'], inInclusiveRange(0, 5));
    expect(data['price'], greaterThan(0));
    expect(data['name'], predicate<String>((value) => value.length <= 120));
    expect(
      data['description'],
      predicate<String>((value) => value.isNotEmpty && value.length <= 2000),
    );
    expect(data['brand'], predicate<String>((value) => value.length <= 80));
    expect(data['sizes'], hasLength(lessThanOrEqualTo(12)));
    expect(data['colors'], hasLength(lessThanOrEqualTo(12)));
    expect(data['tags'], hasLength(lessThanOrEqualTo(20)));
    expect(data['images'] ?? const [], hasLength(lessThanOrEqualTo(8)));
    expect(data['imageUrl'], '');
    expect(data['stockBySize'], isA<Map<String, int>>());
    expect(data['createdAt'], same(createdAt));
    expect(data['updatedAt'], same(updatedAt));

    final mrp = data['mrp'];
    if (mrp != null) {
      expect(mrp, greaterThanOrEqualTo(data['price']! as num));
    }
    expect(data['discountPercent'], isA<int>());
    expect(data['discountPercent'], inInclusiveRange(0, 90));
  });
}
