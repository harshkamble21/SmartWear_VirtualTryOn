import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:virtual_try_on_ai/features/catalog/models/garment_model.dart';
import 'package:virtual_try_on_ai/features/catalog/models/product.dart';
import 'package:virtual_try_on_ai/features/catalog/repositories/product_repository.dart';

Map<String, dynamic> _productData({
  String category = 'cargo-pants',
  Object rating = 0,
}) => {
  'name': 'Demo cargo trousers',
  'price': 2199,
  'category': category,
  'description': 'Sample product description',
  'imageUrl': 'https://res.cloudinary.com/swffcbyf/image/upload/v123/smartwear/products/demo-item.jpg',
  'rating': rating,
  'reviewCount': 0,
  'isActive': true,
  'isDemoData': true,
  'cloudinaryPublicId': 'smartwear/products/demo-item',
  'createdAt': Timestamp.fromDate(DateTime.utc(2026)),
  'updatedAt': Timestamp.fromDate(DateTime.utc(2026)),
};

void main() {
  test('parses a product and maps its try-on category to bottoms', () {
    final product = Product.fromMap(id: 'stable-id', data: _productData());

    expect(product.id, 'stable-id');
    expect(product.category, GarmentCategory.cargoPants);
    expect(product.toGarment().category.modelCategory, 'bottoms');
    expect(product.isDemoData, isTrue);
    expect(product.price, 2199);
    expect(product.cloudinaryPublicId, 'smartwear/products/demo-item');
    expect(product.toGarment().imageUrl, product.imageUrl);
    expect(product.toGarment().cloudinaryPublicId, product.cloudinaryPublicId);
    expect(product.toGarment().hasTryOnImage, isTrue);
    expect(product.hasTryOnSettings, isFalse);
    expect(
      product.toFirestore(
        createdAt: Timestamp.now(),
        updatedAt: Timestamp.now(),
      )['cloudinaryPublicId'],
      'smartwear/products/demo-item',
    );
  });

  test('try-on settings round-trip and require all three values', () {
    final product = Product.fromMap(
      id: 'configured',
      data: {
        ..._productData(),
        'tryOnEnabled': true,
        'tryOnCategory': 'bottoms',
        'tryOnGarmentPhotoType': 'model',
        'tryOnSteps': 15,
      },
    );

    expect(product.hasTryOnSettings, isTrue);
    expect(product.tryOnEnabled, isTrue);
    expect(product.toGarment().tryOnCategory, 'bottoms');
    expect(product.toGarment().tryOnGarmentPhotoType, 'model');
    expect(product.toGarment().tryOnSteps, 15);
    final saved = product.toFirestore(
      createdAt: Timestamp.now(),
      updatedAt: Timestamp.now(),
    );
    expect(saved['tryOnCategory'], 'bottoms');
    expect(saved['tryOnGarmentPhotoType'], 'model');
    expect(saved['tryOnSteps'], 15);
    expect(saved['tryOnEnabled'], isTrue);
    expect(product.copyWith(tryOnSteps: 20).tryOnSteps, 20);
    final incomplete = Product.fromMap(
      id: 'incomplete',
      data: {..._productData(), 'tryOnCategory': 'bottoms'},
    );
    expect(incomplete.hasTryOnSettings, isFalse);
  });

  test('product without an uploaded image cannot be used for try-on', () {
    final product = Product.fromMap(
      id: 'no-image',
      data: {..._productData(), 'imageUrl': '', 'cloudinaryPublicId': ''},
    );

    expect(product.toGarment().hasTryOnImage, isFalse);
  });

  test('selected garment keeps its Cloudinary product image for try-on', () {
    final product = Product.fromMap(
      id: 'linen-shirt',
      data: {
        ..._productData(),
        'imageUrl': 'https://res.cloudinary.com/swffcbyf/image/upload/v123/smartwear/products/linen-shirt.jpg',
        'cloudinaryPublicId': 'smartwear/products/linen-shirt',
      },
    );

    final garment = product.toGarment();
    expect(garment.imageUrl, product.imageUrl);
    expect(garment.cloudinaryPublicId, product.cloudinaryPublicId);
    expect(garment.hasTryOnImage, isTrue);
  });

  test('maps dresses to the FASHN one-pieces category', () {
    final product = Product.fromMap(
      id: 'demo-dress',
      data: _productData(category: 'dresses'),
    );

    expect(product.toGarment().category.modelCategory, 'one-pieces');
  });

  test('identifies one-size products and formats delivery estimates', () {
    final product = Product.fromMap(
      id: 'one-size',
      data: {
        ..._productData(),
        'sizes': ['Free Size'],
        'deliveryMinDays': 5,
        'deliveryMaxDays': 5,
      },
    );

    expect(product.isOneSize, isTrue);
    expect(product.deliveryLabel, 'Delivery in 5 days');
  });

  test('rejects malformed Firestore product fields', () {
    expect(
      () => Product.fromMap(
        id: 'invalid',
        data: _productData(category: 'unsupported'),
      ),
      throwsFormatException,
    );
    expect(
      () => Product.fromMap(
        id: 'invalid-rating',
        data: _productData(rating: 'five'),
      ),
      throwsFormatException,
    );
  });

  test('demo catalog seed has stable IDs across required categories', () {
    expect(demoProducts, hasLength(22));
    expect(demoProducts.map((product) => product.id).toSet(), hasLength(22));
    expect(
      demoProducts.map((product) => product.category).toSet(),
      containsAll({
        GarmentCategory.tshirts,
        GarmentCategory.shirts,
        GarmentCategory.jeans,
        GarmentCategory.trousers,
        GarmentCategory.dresses,
        GarmentCategory.hoodies,
        GarmentCategory.jackets,
        GarmentCategory.cargoPants,
      }),
    );
    expect(demoProducts.every((product) => product.isDemoData), isTrue);
    final detailedProducts = demoProducts.where(
      (product) => product.id.startsWith('detail-demo-'),
    );
    expect(detailedProducts, hasLength(12));
    expect(
      detailedProducts.every(
        (product) =>
            product.sku.isNotEmpty &&
            product.material.isNotEmpty &&
            product.fabricCare.isNotEmpty &&
            product.highlights.isNotEmpty &&
            product.specifications.isNotEmpty &&
            product.occasion.isNotEmpty &&
            product.offers.isNotEmpty &&
            product.reviewsSample.isNotEmpty,
      ),
      isTrue,
    );
  });

  test('admin access requires an explicit true custom claim', () {
    expect(hasAdminClaim({'admin': true}), isTrue);
    expect(hasAdminClaim({'admin': false}), isFalse);
    expect(hasAdminClaim(null), isFalse);
    expect(hasAdminClaim({'role': 'admin'}), isFalse);
  });

  test('parses an old-shaped product map without any new fields', () {
    final oldData = _productData();
    expect(oldData.containsKey('images'), isFalse);
    expect(oldData.containsKey('mrp'), isFalse);
    expect(oldData.containsKey('discountPercent'), isFalse);
    expect(oldData.containsKey('sizes'), isFalse);
    expect(oldData.containsKey('stockBySize'), isFalse);

    final product = Product.fromMap(id: 'old-doc-id', data: oldData);
    expect(product.id, 'old-doc-id');
    expect(product.tryOnEnabled, isFalse);
    expect(product.images, [product.imageUrl]);
    expect(product.allImages, [product.imageUrl]);
    expect(product.mrp, isNull);
    expect(product.discountPercent, 0);
    expect(product.sizes, isEmpty);
    expect(product.stockBySize, isEmpty);
    expect(product.inStock, isTrue);
    expect(product.isLowStock, isFalse);
    expect(product.stockFor('M'), 10);
    expect(product.gender, 'unisex');
    expect(product.subCategory, isEmpty);
    expect(product.sku, isEmpty);
    expect(product.material, isEmpty);
    expect(product.fabricCare, isEmpty);
    expect(product.fit, 'Regular');
    expect(product.pattern, 'Solid');
    expect(product.sleeveLength, 'Not applicable');
    expect(product.neckType, 'Not applicable');
    expect(product.occasion, isEmpty);
    expect(product.highlights, isEmpty);
    expect(product.specifications, isEmpty);
    expect(product.countryOfOrigin, 'India');
    expect(product.returnDays, 14);
    expect(product.codAvailable, isTrue);
    expect(product.deliveryMinDays, 3);
    expect(product.deliveryMaxDays, 6);
    expect(product.deliveryLabel, 'Delivery in 3-6 days');
    expect(product.offers, isEmpty);
    expect(product.reviewsSample, isEmpty);
  });

  test('parses new fields and computes effectiveMrp and effectiveDiscountPercent correctly', () {
    final data = {
      ..._productData(),
      'images': [
        'https://res.cloudinary.com/swffcbyf/image/upload/v1/img1.jpg',
        'https://res.cloudinary.com/swffcbyf/image/upload/v1/img2.jpg',
      ],
      'mrp': 2999.0,
      'discountPercent': 0,
      'sizes': ['S', 'M', 'L'],
      'stockBySize': {'S': 2, 'M': 0, 'L': 1},
      'colors': ['Black', 'Navy'],
      'brand': 'Smart Wear',
      'tags': ['streetwear', 'oversized'],
      'isFeatured': true,
      'tryOnImageUrl':
          'https://res.cloudinary.com/swffcbyf/image/upload/v1/flatlay.jpg',
      'tryOnPublicId': 'smartwear/flatlay',
    };

    final product = Product.fromMap(id: 'new-doc-id', data: data);
    expect(product.images.length, 2);
    expect(
      product.imageUrl,
      'https://res.cloudinary.com/swffcbyf/image/upload/v1/img1.jpg',
    );
    expect(product.allImages, product.images);
    expect(product.effectiveMrp, 2999.0);
    expect(product.effectiveDiscountPercent, 27);
    expect(product.brand, 'Smart Wear');
    expect(product.isFeatured, isTrue);
    expect(product.inStock, isTrue);
    expect(product.stockFor('S'), 2);
    expect(product.stockFor('M'), 0);
    expect(product.stockFor('XL'), 0);
    expect(product.isLowStock, isTrue);
    expect(product.hasTryOnImage, isTrue);

    final firestoreMap = product.toFirestore(
      createdAt: Timestamp.now(),
      updatedAt: Timestamp.now(),
    );
    expect(firestoreMap['mrp'], 2999.0);
    expect(firestoreMap['brand'], 'Smart Wear');
    expect(firestoreMap['sizes'], ['S', 'M', 'L']);
  });

  test('parses, serializes, copies, and compares product metadata', () {
    final data = {
      ..._productData(),
      'gender': 'women',
      'subCategory': 'Relaxed',
      'sku': 'SW-RELAXED-01',
      'material': '100% Cotton',
      'fabricCare': ['Machine wash cold'],
      'fit': 'Relaxed',
      'pattern': 'Striped',
      'sleeveLength': 'Half',
      'neckType': 'V-neck',
      'occasion': ['Casual', 'Office'],
      'highlights': ['Soft cotton weave'],
      'specifications': {'Length': 'Regular'},
      'countryOfOrigin': 'India',
      'returnDays': 10,
      'codAvailable': false,
      'deliveryMinDays': 2,
      'deliveryMaxDays': 4,
      'offers': ['Extra 10% off with code WEAR10'],
      'reviewsSample': [
        {
          'name': 'Asha',
          'rating': 4.5,
          'comment': 'Comfortable fit.',
          'date': 'Oct 2026',
        },
      ],
    };

    final product = Product.fromMap(id: 'metadata-product', data: data);
    expect(product.gender, 'women');
    expect(product.subCategory, 'Relaxed');
    expect(product.sku, 'SW-RELAXED-01');
    expect(product.material, '100% Cotton');
    expect(product.fabricCare, ['Machine wash cold']);
    expect(product.fit, 'Relaxed');
    expect(product.pattern, 'Striped');
    expect(product.sleeveLength, 'Half');
    expect(product.neckType, 'V-neck');
    expect(product.occasion, ['Casual', 'Office']);
    expect(product.highlights, ['Soft cotton weave']);
    expect(product.specifications, {'Length': 'Regular'});
    expect(product.countryOfOrigin, 'India');
    expect(product.returnDays, 10);
    expect(product.codAvailable, isFalse);
    expect(product.deliveryLabel, 'Delivery in 2-4 days');
    expect(product.offers, ['Extra 10% off with code WEAR10']);
    expect(product.reviewsSample.single.name, 'Asha');

    final serialized = product.toFirestore(
      createdAt: Timestamp.now(),
      updatedAt: Timestamp.now(),
    );
    expect(serialized['gender'], 'women');
    expect(serialized['specifications'], {'Length': 'Regular'});
    expect(serialized['reviewsSample'], [
      {
        'name': 'Asha',
        'rating': 4.5,
        'comment': 'Comfortable fit.',
        'date': 'Oct 2026',
      },
    ]);

    final copy = product.copyWith(material: 'Cotton poplin');
    expect(copy.material, 'Cotton poplin');
    expect(copy, isNot(product));
    expect(product.copyWith(), product);
    expect(product.hashCode, product.copyWith().hashCode);
  });

  test('rejects invalid metadata values and delivery ranges', () {
    for (final invalid in [
      {'gender': 'all'},
      {'fit': 'Tight'},
      {'fabricCare': List.filled(7, 'Wash cold')},
      {'highlights': List.filled(7, 'Highlight')},
      {
        'specifications': Map.fromEntries(
          List.generate(21, (i) => MapEntry('$i', 'value')),
        ),
      },
      {'returnDays': 61},
      {'deliveryMinDays': 8, 'deliveryMaxDays': 4},
      {
        'reviewsSample': List.filled(4, {
          'name': 'Asha',
          'rating': 5,
          'comment': 'Nice.',
          'date': 'Oct 2026',
        }),
      },
    ]) {
      expect(
        () => Product.fromMap(
          id: 'invalid-metadata',
          data: {..._productData(), ...invalid},
        ),
        throwsFormatException,
      );
    }
  });
}
