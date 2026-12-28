import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:virtual_try_on_ai/features/catalog/models/garment_model.dart';

class ProductReview {
  const ProductReview({
    required this.name,
    required this.rating,
    required this.comment,
    required this.date,
  });

  final String name;
  final num rating;
  final String comment;
  final String date;

  factory ProductReview.fromMap(Map<String, dynamic> data) {
    if (data['name'] is! String ||
        data['rating'] is! num ||
        !(data['rating'] as num).isFinite ||
        (data['rating'] as num) < 0 ||
        (data['rating'] as num) > 5 ||
        data['comment'] is! String ||
        data['date'] is! String) {
      throw const FormatException('Review has missing or invalid fields.');
    }
    return ProductReview(
      name: data['name'] as String,
      rating: data['rating'] as num,
      comment: data['comment'] as String,
      date: data['date'] as String,
    );
  }

  Map<String, Object> toFirestore() => {
    'name': name,
    'rating': rating,
    'comment': comment,
    'date': date,
  };

  @override
  bool operator ==(Object other) =>
      other is ProductReview &&
      other.name == name &&
      other.rating == rating &&
      other.comment == comment &&
      other.date == date;

  @override
  int get hashCode => Object.hash(name, rating, comment, date);
}

String _optionalText(
  Map<String, dynamic> data,
  String key, {
  String defaultValue = '',
}) {
  final value = data[key];
  if (value == null) return defaultValue;
  if (value is! String) {
    throw FormatException('Product field "$key" must be a string.');
  }
  return value;
}

String _optionalEnum(
  Map<String, dynamic> data,
  String key,
  String defaultValue,
  Set<String> allowed,
) {
  final value = data[key];
  if (value == null) return defaultValue;
  if (value is! String || !allowed.contains(value)) {
    throw FormatException('Product field "$key" has an invalid value.');
  }
  return value;
}

List<String> _optionalStringList(
  Map<String, dynamic> data,
  String key, {
  int maxItems = 6,
}) {
  final value = data[key];
  if (value == null) return const [];
  if (value is! List ||
      value.length > maxItems ||
      value.any((item) => item is! String)) {
    throw FormatException('Product field "$key" must be a list of strings.');
  }
  return List<String>.unmodifiable(value.cast<String>());
}

int _optionalInteger(
  Map<String, dynamic> data,
  String key,
  int defaultValue,
  int minimum,
  int maximum,
) {
  final value = data[key];
  if (value == null) return defaultValue;
  if (value is! int || value < minimum || value > maximum) {
    throw FormatException('Product field "$key" has an invalid value.');
  }
  return value;
}

int _mapHash<K extends Comparable<K>, V>(Map<K, V> values) {
  final entries = values.entries.toList()
    ..sort((first, second) => first.key.compareTo(second.key));
  return Object.hashAll(
    entries.map((entry) => Object.hash(entry.key, entry.value)),
  );
}

class Product {
  const Product({
    required this.id,
    required this.name,
    required this.price,
    required this.category,
    required this.description,
    required this.imageUrl,
    required this.rating,
    required this.reviewCount,
    required this.isActive,
    required this.isDemoData,
    this.cloudinaryPublicId = '',
    this.createdAt,
    this.updatedAt,
    this.images = const [],
    this.mrp,
    this.discountPercent = 0,
    this.sizes = const [],
    this.stockBySize = const {},
    this.colors = const [],
    this.brand = '',
    this.tags = const [],
    this.isFeatured = false,
    this.tryOnImageUrl = '',
    this.tryOnPublicId = '',
    this.tryOnEnabled = false,
    this.tryOnCategory,
    this.tryOnGarmentPhotoType = 'model',
    this.tryOnSteps = 20,
    this.gender = 'unisex',
    this.subCategory = '',
    this.sku = '',
    this.material = '',
    this.fabricCare = const [],
    this.fit = 'Regular',
    this.pattern = 'Solid',
    this.sleeveLength = 'Not applicable',
    this.neckType = 'Not applicable',
    this.occasion = const [],
    this.highlights = const [],
    this.specifications = const {},
    this.countryOfOrigin = 'India',
    this.returnDays = 14,
    this.codAvailable = true,
    this.deliveryMinDays = 3,
    this.deliveryMaxDays = 6,
    this.offers = const [],
    this.reviewsSample = const [],
  });

  final String id;
  final String name;
  final num price;
  final GarmentCategory category;
  final String description;
  final String imageUrl;
  final num rating;
  final int reviewCount;
  final bool isActive;
  final bool isDemoData;
  final String cloudinaryPublicId;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  // New e-commerce fields
  final List<String> images;
  final double? mrp;
  final int discountPercent;
  final List<String> sizes;
  final Map<String, int> stockBySize;
  final List<String> colors;
  final String brand;
  final List<String> tags;
  final bool isFeatured;
  final String tryOnImageUrl;
  final String tryOnPublicId;
  final bool tryOnEnabled;
  final String? tryOnCategory;
  final String? tryOnGarmentPhotoType;
  final int? tryOnSteps;
  final String gender;
  final String subCategory;
  final String sku;
  final String material;
  final List<String> fabricCare;
  final String fit;
  final String pattern;
  final String sleeveLength;
  final String neckType;
  final List<String> occasion;
  final List<String> highlights;
  final Map<String, String> specifications;
  final String countryOfOrigin;
  final int returnDays;
  final bool codAvailable;
  final int deliveryMinDays;
  final int deliveryMaxDays;
  final List<String> offers;
  final List<ProductReview> reviewsSample;

  // Computed helpers
  bool get isOneSize =>
      sizes.length == 1 &&
      const {
        'one size',
        'one-size',
        'free size',
        'free',
      }.contains(sizes.single.toLowerCase());

  String get deliveryLabel => deliveryMinDays == deliveryMaxDays
      ? 'Delivery in $deliveryMinDays days'
      : 'Delivery in $deliveryMinDays-$deliveryMaxDays days';

  double? get effectiveMrp {
    if (mrp != null && mrp! > price) return mrp;
    if (mrp == null && discountPercent > 0 && discountPercent < 100) {
      return (price / (1 - (discountPercent / 100))).roundToDouble();
    }
    return null;
  }

  int get effectiveDiscountPercent {
    if (discountPercent > 0) return discountPercent;
    if (mrp != null && mrp! > price) {
      return (((mrp! - price) / mrp!) * 100).round();
    }
    return 0;
  }

  bool get inStock {
    if (stockBySize.isEmpty) return true;
    return stockBySize.values.any((qty) => qty > 0);
  }

  int stockFor(String size) {
    if (stockBySize.containsKey(size)) return stockBySize[size]!;
    if (stockBySize.isEmpty) return 10;
    return 0;
  }

  bool get isLowStock {
    if (stockBySize.isEmpty) return false;
    final total = stockBySize.values.fold(0, (subtotal, val) => subtotal + val);
    return inStock && total <= 5;
  }

  List<String> get allImages {
    if (images.isNotEmpty) return List.unmodifiable(images);
    if (imageUrl.isNotEmpty) return [imageUrl];
    return const <String>[];
  }

  bool get hasTryOnImage =>
      (tryOnImageUrl.isNotEmpty && tryOnPublicId.isNotEmpty) ||
      (imageUrl.isNotEmpty && cloudinaryPublicId.isNotEmpty);

  bool get hasTryOnSettings =>
      tryOnCategory != null &&
      tryOnGarmentPhotoType != null &&
      tryOnSteps != null;

  factory Product.fromFirestore(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) => Product.fromMap(id: document.id, data: document.data());

  factory Product.fromMap({
    required String id,
    required Map<String, dynamic> data,
  }) {
    final categoryKey = data['category'];
    final category = categoryKey is String
        ? GarmentCategory.fromKey(categoryKey)
        : null;
    if (category == null ||
        data['name'] is! String ||
        data['price'] is! num ||
        !(data['price'] as num).isFinite ||
        (data['price'] as num) <= 0 ||
        data['description'] is! String ||
        data['imageUrl'] is! String ||
        data['rating'] is! num ||
        !(data['rating'] as num).isFinite ||
        (data['rating'] as num) < 0 ||
        (data['rating'] as num) > 5 ||
        data['reviewCount'] is! int ||
        (data['reviewCount'] as int) < 0 ||
        data['isActive'] is! bool ||
        data['isDemoData'] is! bool ||
        (data['cloudinaryPublicId'] != null &&
            data['cloudinaryPublicId'] is! String) ||
        data['createdAt'] is! Timestamp ||
        data['updatedAt'] is! Timestamp) {
      throw FormatException('Product $id has missing or invalid fields.');
    }

    final rawImages =
        (data['images'] as List?)
            ?.map((e) => e.toString())
            .where((s) => s.isNotEmpty)
            .toList() ??
        const <String>[];
    final rawImageUrl = data['imageUrl'] as String;
    final primaryImageUrl = rawImages.isNotEmpty
        ? rawImages.first
        : rawImageUrl;
    final imagesList = rawImages.isNotEmpty
        ? rawImages
        : (primaryImageUrl.isNotEmpty ? [primaryImageUrl] : const <String>[]);

    final mrpVal = data['mrp'];
    final mrp = (mrpVal is num && mrpVal.isFinite && mrpVal > 0)
        ? mrpVal.toDouble()
        : null;

    final discountVal = data['discountPercent'];
    final discountPercent = (discountVal is num && discountVal.isFinite)
        ? discountVal.toInt().clamp(0, 90)
        : 0;

    final sizes =
        (data['sizes'] as List?)
            ?.map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList() ??
        const <String>[];

    final stockMap = <String, int>{};
    if (data['stockBySize'] is Map) {
      (data['stockBySize'] as Map).forEach((k, v) {
        if (k != null && v is num && v.isFinite) {
          stockMap[k.toString()] = v.toInt().clamp(0, 99999);
        }
      });
    }

    final colors =
        (data['colors'] as List?)
            ?.map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList() ??
        const <String>[];

    final brand = data['brand'] is String ? data['brand'] as String : '';
    final tags =
        (data['tags'] as List?)
            ?.map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList() ??
        const <String>[];

    final isFeatured = data['isFeatured'] is bool
        ? data['isFeatured'] as bool
        : false;
    final tryOnImageUrl = data['tryOnImageUrl'] is String
        ? data['tryOnImageUrl'] as String
        : '';
    final tryOnPublicId = data['tryOnPublicId'] is String
        ? data['tryOnPublicId'] as String
        : '';
    final tryOnEnabled = data['tryOnEnabled'] is bool
        ? data['tryOnEnabled'] as bool
        : false;
    final tryOnCategory = data['tryOnCategory'] is String
        ? data['tryOnCategory'] as String
        : null;
    final tryOnGarmentPhotoType = data['tryOnGarmentPhotoType'] is String
        ? data['tryOnGarmentPhotoType'] as String
        : null;
    final tryOnSteps = data['tryOnSteps'] is int
        ? data['tryOnSteps'] as int
        : null;
    if (tryOnCategory != null &&
        !{'tops', 'bottoms', 'one-pieces'}.contains(tryOnCategory)) {
      throw const FormatException('Product field "tryOnCategory" is invalid.');
    }
    if (tryOnGarmentPhotoType != null &&
        !{'model', 'flat-lay'}.contains(tryOnGarmentPhotoType)) {
      throw const FormatException(
        'Product field "tryOnGarmentPhotoType" is invalid.',
      );
    }
    if (tryOnSteps != null && !{15, 20}.contains(tryOnSteps)) {
      throw const FormatException('Product field "tryOnSteps" is invalid.');
    }
    final gender = _optionalEnum(data, 'gender', 'unisex', const {
      'men',
      'women',
      'unisex',
    });
    final fit = _optionalEnum(data, 'fit', 'Regular', const {
      'Regular',
      'Slim',
      'Oversized',
      'Relaxed',
    });
    final pattern = _optionalEnum(data, 'pattern', 'Solid', const {
      'Solid',
      'Printed',
      'Striped',
      'Checked',
      'Embroidered',
    });
    final sleeveLength = _optionalEnum(
      data,
      'sleeveLength',
      'Not applicable',
      const {'Full', 'Half', 'Sleeveless', 'Not applicable'},
    );
    final neckType = _optionalEnum(data, 'neckType', 'Not applicable', const {
      'Round',
      'V-neck',
      'Collar',
      'Not applicable',
    });
    final fabricCare = _optionalStringList(data, 'fabricCare');
    final occasion = _optionalStringList(data, 'occasion');
    final highlights = _optionalStringList(data, 'highlights');
    final offers = _optionalStringList(data, 'offers');
    final rawSpecifications = data['specifications'];
    final specifications = <String, String>{};
    if (rawSpecifications != null) {
      if (rawSpecifications is! Map || rawSpecifications.length > 20) {
        throw const FormatException(
          'Product field "specifications" must be a map of strings.',
        );
      }
      for (final entry in rawSpecifications.entries) {
        final key = entry.key;
        final value = entry.value;
        if (key is! String || value is! String) {
          throw const FormatException(
            'Product field "specifications" must be a map of strings.',
          );
        }
        specifications[key] = value;
      }
    }
    final returnDays = _optionalInteger(data, 'returnDays', 14, 0, 60);
    final deliveryMinDays = _optionalInteger(data, 'deliveryMinDays', 3, 1, 30);
    final deliveryMaxDays = _optionalInteger(data, 'deliveryMaxDays', 6, 1, 30);
    if (deliveryMinDays > deliveryMaxDays) {
      throw const FormatException(
        'Product delivery minimum cannot exceed its maximum.',
      );
    }
    final codAvailable = data['codAvailable'] ?? true;
    if (codAvailable is! bool) {
      throw const FormatException(
        'Product field "codAvailable" must be a boolean.',
      );
    }
    final rawReviews = data['reviewsSample'];
    final reviewsSample = <ProductReview>[];
    if (rawReviews != null) {
      if (rawReviews is! List || rawReviews.length > 3) {
        throw const FormatException(
          'Product field "reviewsSample" must contain at most 3 reviews.',
        );
      }
      for (final review in rawReviews) {
        if (review is! Map) {
          throw const FormatException(
            'Product reviews must be maps of review details.',
          );
        }
        reviewsSample.add(
          ProductReview.fromMap(Map<String, dynamic>.from(review)),
        );
      }
    }

    return Product(
      id: id,
      name: data['name'] as String,
      price: data['price'] as num,
      category: category,
      description: data['description'] as String,
      imageUrl: primaryImageUrl,
      rating: data['rating'] as num,
      reviewCount: data['reviewCount'] as int,
      isActive: data['isActive'] as bool,
      isDemoData: data['isDemoData'] as bool? ?? false,
      cloudinaryPublicId: data['cloudinaryPublicId'] as String? ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
      images: imagesList,
      mrp: mrp,
      discountPercent: discountPercent,
      sizes: sizes,
      stockBySize: stockMap,
      colors: colors,
      brand: brand,
      tags: tags,
      isFeatured: isFeatured,
      tryOnImageUrl: tryOnImageUrl,
      tryOnPublicId: tryOnPublicId,
      tryOnEnabled: tryOnEnabled,
      tryOnCategory: tryOnCategory,
      tryOnGarmentPhotoType: tryOnGarmentPhotoType,
      tryOnSteps: tryOnSteps,
      gender: gender,
      subCategory: _optionalText(data, 'subCategory'),
      sku: _optionalText(data, 'sku'),
      material: _optionalText(data, 'material'),
      fabricCare: fabricCare,
      fit: fit,
      pattern: pattern,
      sleeveLength: sleeveLength,
      neckType: neckType,
      occasion: occasion,
      highlights: highlights,
      specifications: Map.unmodifiable(specifications),
      countryOfOrigin: _optionalText(
        data,
        'countryOfOrigin',
        defaultValue: 'India',
      ),
      returnDays: returnDays,
      codAvailable: codAvailable,
      deliveryMinDays: deliveryMinDays,
      deliveryMaxDays: deliveryMaxDays,
      offers: offers,
      reviewsSample: List.unmodifiable(reviewsSample),
    );
  }

  Map<String, Object> toFirestore({
    required Object createdAt,
    required Object updatedAt,
  }) {
    final primary = images.isNotEmpty ? images.first : imageUrl;
    final map = <String, Object>{
      'name': name,
      'price': price,
      'category': category.key,
      'description': description,
      'imageUrl': primary,
      'rating': rating,
      'reviewCount': reviewCount,
      'isActive': isActive,
      'isDemoData': isDemoData,
      'cloudinaryPublicId': cloudinaryPublicId,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
    void addOptional(String key, Object value) {
      if (value is String && value.isEmpty) return;
      if (value is Iterable && value.isEmpty) return;
      if (value is Map && value.isEmpty) return;
      map[key] = value;
    }

    addOptional(
      'images',
      images.isNotEmpty ? images : (primary.isNotEmpty ? [primary] : []),
    );
    addOptional('discountPercent', discountPercent);
    addOptional('sizes', sizes);
    addOptional('stockBySize', stockBySize);
    addOptional('colors', colors);
    addOptional('brand', brand);
    addOptional('tags', tags);
    addOptional('isFeatured', isFeatured);
    addOptional('tryOnImageUrl', tryOnImageUrl);
    addOptional('tryOnPublicId', tryOnPublicId);
    if (tryOnEnabled) map['tryOnEnabled'] = true;
    if (tryOnCategory != null) map['tryOnCategory'] = tryOnCategory!;
    if (tryOnGarmentPhotoType != null) {
      map['tryOnGarmentPhotoType'] = tryOnGarmentPhotoType!;
    }
    if (tryOnSteps != null) map['tryOnSteps'] = tryOnSteps!;
    addOptional('gender', gender);
    addOptional('subCategory', subCategory);
    addOptional('sku', sku);
    addOptional('material', material);
    addOptional('fabricCare', fabricCare);
    addOptional('fit', fit);
    addOptional('pattern', pattern);
    addOptional('sleeveLength', sleeveLength);
    addOptional('neckType', neckType);
    addOptional('occasion', occasion);
    addOptional('highlights', highlights);
    addOptional('specifications', specifications);
    addOptional('countryOfOrigin', countryOfOrigin);
    addOptional('returnDays', returnDays);
    addOptional('codAvailable', codAvailable);
    addOptional('deliveryMinDays', deliveryMinDays);
    addOptional('deliveryMaxDays', deliveryMaxDays);
    addOptional('offers', offers);
    addOptional(
      'reviewsSample',
      reviewsSample.map((review) => review.toFirestore()).toList(),
    );
    if (mrp != null) {
      map['mrp'] = mrp!;
    }
    return map;
  }

  Product copyWith({
    String? id,
    String? name,
    num? price,
    GarmentCategory? category,
    String? description,
    String? imageUrl,
    num? rating,
    int? reviewCount,
    bool? isActive,
    bool? isDemoData,
    String? cloudinaryPublicId,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<String>? images,
    double? mrp,
    int? discountPercent,
    List<String>? sizes,
    Map<String, int>? stockBySize,
    List<String>? colors,
    String? brand,
    List<String>? tags,
    bool? isFeatured,
    String? tryOnImageUrl,
    String? tryOnPublicId,
    bool? tryOnEnabled,
    String? tryOnCategory,
    String? tryOnGarmentPhotoType,
    int? tryOnSteps,
    String? gender,
    String? subCategory,
    String? sku,
    String? material,
    List<String>? fabricCare,
    String? fit,
    String? pattern,
    String? sleeveLength,
    String? neckType,
    List<String>? occasion,
    List<String>? highlights,
    Map<String, String>? specifications,
    String? countryOfOrigin,
    int? returnDays,
    bool? codAvailable,
    int? deliveryMinDays,
    int? deliveryMaxDays,
    List<String>? offers,
    List<ProductReview>? reviewsSample,
  }) {
    final nextImages = images ?? this.images;
    final nextImageUrl =
        imageUrl ?? (nextImages.isNotEmpty ? nextImages.first : this.imageUrl);
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      price: price ?? this.price,
      category: category ?? this.category,
      description: description ?? this.description,
      imageUrl: nextImageUrl,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      isActive: isActive ?? this.isActive,
      isDemoData: isDemoData ?? this.isDemoData,
      cloudinaryPublicId: cloudinaryPublicId ?? this.cloudinaryPublicId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      images: nextImages,
      mrp: mrp ?? this.mrp,
      discountPercent: discountPercent ?? this.discountPercent,
      sizes: sizes ?? this.sizes,
      stockBySize: stockBySize ?? this.stockBySize,
      colors: colors ?? this.colors,
      brand: brand ?? this.brand,
      tags: tags ?? this.tags,
      isFeatured: isFeatured ?? this.isFeatured,
      tryOnImageUrl: tryOnImageUrl ?? this.tryOnImageUrl,
      tryOnPublicId: tryOnPublicId ?? this.tryOnPublicId,
      tryOnEnabled: tryOnEnabled ?? this.tryOnEnabled,
      tryOnCategory: tryOnCategory ?? this.tryOnCategory,
      tryOnGarmentPhotoType:
          tryOnGarmentPhotoType ?? this.tryOnGarmentPhotoType,
      tryOnSteps: tryOnSteps ?? this.tryOnSteps,
      gender: gender ?? this.gender,
      subCategory: subCategory ?? this.subCategory,
      sku: sku ?? this.sku,
      material: material ?? this.material,
      fabricCare: fabricCare ?? this.fabricCare,
      fit: fit ?? this.fit,
      pattern: pattern ?? this.pattern,
      sleeveLength: sleeveLength ?? this.sleeveLength,
      neckType: neckType ?? this.neckType,
      occasion: occasion ?? this.occasion,
      highlights: highlights ?? this.highlights,
      specifications: specifications ?? this.specifications,
      countryOfOrigin: countryOfOrigin ?? this.countryOfOrigin,
      returnDays: returnDays ?? this.returnDays,
      codAvailable: codAvailable ?? this.codAvailable,
      deliveryMinDays: deliveryMinDays ?? this.deliveryMinDays,
      deliveryMaxDays: deliveryMaxDays ?? this.deliveryMaxDays,
      offers: offers ?? this.offers,
      reviewsSample: reviewsSample ?? this.reviewsSample,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Product &&
      other.id == id &&
      other.name == name &&
      other.price == price &&
      other.category == category &&
      other.description == description &&
      other.imageUrl == imageUrl &&
      other.rating == rating &&
      other.reviewCount == reviewCount &&
      other.isActive == isActive &&
      other.isDemoData == isDemoData &&
      other.cloudinaryPublicId == cloudinaryPublicId &&
      other.createdAt == createdAt &&
      other.updatedAt == updatedAt &&
      listEquals(other.images, images) &&
      other.mrp == mrp &&
      other.discountPercent == discountPercent &&
      listEquals(other.sizes, sizes) &&
      mapEquals(other.stockBySize, stockBySize) &&
      listEquals(other.colors, colors) &&
      other.brand == brand &&
      listEquals(other.tags, tags) &&
      other.isFeatured == isFeatured &&
      other.tryOnImageUrl == tryOnImageUrl &&
      other.tryOnPublicId == tryOnPublicId &&
      other.tryOnEnabled == tryOnEnabled &&
      other.tryOnCategory == tryOnCategory &&
      other.tryOnGarmentPhotoType == tryOnGarmentPhotoType &&
      other.tryOnSteps == tryOnSteps &&
      other.gender == gender &&
      other.subCategory == subCategory &&
      other.sku == sku &&
      other.material == material &&
      listEquals(other.fabricCare, fabricCare) &&
      other.fit == fit &&
      other.pattern == pattern &&
      other.sleeveLength == sleeveLength &&
      other.neckType == neckType &&
      listEquals(other.occasion, occasion) &&
      listEquals(other.highlights, highlights) &&
      mapEquals(other.specifications, specifications) &&
      other.countryOfOrigin == countryOfOrigin &&
      other.returnDays == returnDays &&
      other.codAvailable == codAvailable &&
      other.deliveryMinDays == deliveryMinDays &&
      other.deliveryMaxDays == deliveryMaxDays &&
      listEquals(other.offers, offers) &&
      listEquals(other.reviewsSample, reviewsSample);

  @override
  int get hashCode => Object.hashAll([
    id,
    name,
    price,
    category,
    description,
    imageUrl,
    rating,
    reviewCount,
    isActive,
    isDemoData,
    cloudinaryPublicId,
    createdAt,
    updatedAt,
    Object.hashAll(images),
    mrp,
    discountPercent,
    Object.hashAll(sizes),
    _mapHash(stockBySize),
    Object.hashAll(colors),
    brand,
    Object.hashAll(tags),
    isFeatured,
    tryOnImageUrl,
    tryOnPublicId,
    tryOnEnabled,
    tryOnCategory,
    tryOnGarmentPhotoType,
    tryOnSteps,
    gender,
    subCategory,
    sku,
    material,
    Object.hashAll(fabricCare),
    fit,
    pattern,
    sleeveLength,
    neckType,
    Object.hashAll(occasion),
    Object.hashAll(highlights),
    _mapHash(specifications),
    countryOfOrigin,
    returnDays,
    codAvailable,
    deliveryMinDays,
    deliveryMaxDays,
    Object.hashAll(offers),
    Object.hashAll(reviewsSample),
  ]);

  Garment toGarment() => Garment(
    id: id,
    name: name,
    category: category,
    assetPath: _placeholderAsset(category),
    description: description,
    imageUrl: tryOnImageUrl.isNotEmpty ? tryOnImageUrl : imageUrl,
    cloudinaryPublicId: tryOnPublicId.isNotEmpty
        ? tryOnPublicId
        : cloudinaryPublicId,
    priceInr: price,
    rating: rating,
    reviewCount: reviewCount,
    isDemoData: isDemoData,
    tryOnEnabled: tryOnEnabled,
    tryOnCategory: tryOnCategory,
    tryOnGarmentPhotoType: tryOnGarmentPhotoType ?? 'model',
    tryOnSteps: tryOnSteps ?? 20,
  );
}

String _placeholderAsset(GarmentCategory category) => switch (category) {
  GarmentCategory.tshirts ||
  GarmentCategory.hoodies ||
  GarmentCategory.jackets => 'assets/garments/tshirts/everyday_tee.svg',
  GarmentCategory.shirts => 'assets/garments/shirts/oxford_shirt.svg',
  GarmentCategory.dresses => 'assets/garments/dresses/daylight_dress.svg',
  GarmentCategory.jeans ||
  GarmentCategory.trousers ||
  GarmentCategory.cargoPants => 'assets/garments/trousers/straight_trouser.svg',
};

const _demoTeeImage =
    'https://images.unsplash.com/photo-1521572163474-6864f9cf17ab?w=900&q=80';
const _demoShirtImage =
    'https://images.unsplash.com/photo-1598808503746-f34c53b9323e?w=900&q=80';
const _demoHoodieImage =
    'https://images.unsplash.com/photo-1556821840-3a63f95609a7?w=900&q=80';
const _demoPoloImage =
    'https://images.unsplash.com/photo-1625910513413-5fc45d2ae7b3?w=900&q=80';
const _demoBlazerImage =
    'https://images.unsplash.com/photo-1507679799987-c73779587ccf?w=900&q=80';
const _demoTankImage =
    'https://images.unsplash.com/photo-1551488831-00ddcb6c6bd3?w=900&q=80';
const _demoDressImage =
    'https://images.unsplash.com/photo-1490481651871-ab68DE25d43d?w=900&q=80';
const _demoTrousersImage =
    'https://images.unsplash.com/photo-1542272604-787c3835535d?w=900&q=80';

Product _detailedDemoProduct({
  required String id,
  required String name,
  required num price,
  required double mrp,
  required GarmentCategory category,
  required String image,
  required String brand,
  required String gender,
  required String subCategory,
  required String material,
  required String fit,
  required String pattern,
  required String sleeveLength,
  required String neckType,
  required List<String> occasion,
  required String highlight,
  required String length,
  required String closure,
  required bool featured,
}) {
  return Product(
    id: id,
    name: name,
    price: price,
    mrp: mrp,
    category: category,
    description:
        'An easy-to-style $material essential designed for comfortable everyday wear.',
    imageUrl: image,
    images: [image],
    rating: 4.6,
    reviewCount: 128,
    isActive: true,
    isDemoData: true,
    sizes: const ['S', 'M', 'L', 'XL'],
    stockBySize: const {'S': 8, 'M': 12, 'L': 9, 'XL': 5},
    colors: const ['Ink', 'Stone'],
    brand: brand,
    tags: const ['demo', 'everyday'],
    isFeatured: featured,
    gender: gender,
    subCategory: subCategory,
    sku: 'SW-${id.replaceAll('detail-demo-', '').toUpperCase()}',
    material: material,
    fabricCare: const ['Machine wash cold', 'Wash with similar colours'],
    fit: fit,
    pattern: pattern,
    sleeveLength: sleeveLength,
    neckType: neckType,
    occasion: occasion,
    highlights: [highlight, 'Soft hand-feel', 'Easy everyday styling'],
    specifications: {
      'Length': length,
      'Closure': closure,
      'Pocket': 'Side pockets',
    },
    countryOfOrigin: 'India',
    returnDays: 14,
    codAvailable: true,
    deliveryMinDays: 3,
    deliveryMaxDays: 6,
    offers: const [
      'Extra 10% off with code WEAR10',
      'Free delivery on orders over ₹999',
    ],
    reviewsSample: const [
      ProductReview(
        name: 'Aarav',
        rating: 4.8,
        comment: 'Comfortable fabric and a neat finish.',
        date: 'Oct 2026',
      ),
      ProductReview(
        name: 'Mira',
        rating: 4.4,
        comment: 'The fit feels true to size.',
        date: 'Sep 2026',
      ),
    ],
  );
}

final demoProducts =
    <Product>[
          Product(
            id: 'demo-tshirt-casual-blue',
            name: 'Tshirt Casual Blue',
            price: 599,
            category: GarmentCategory.jeans,
            description: 'A relaxed cotton tee for everyday styling.',
            imageUrl: '',
            rating: 0,
            reviewCount: 0,
            isActive: true,
            isDemoData: true,
            colors: ['Blue', 'Black', 'White'],
            sizes: ['XS', 'S', 'M', 'L', 'XL', 'XXL'],
            stockBySize: {'M': 5, 'L': 10, 'XL': 8},
            brand: 'SmartWear',
            tags: ['casual', 'trending'],
          ),
          Product(
            id: 'demo-formal-white-shirt',
            name: 'Formal White Shirt',
            price: 999,
            mrp: 1499,
            category: GarmentCategory.shirts,
            description: 'A crisp button-down shirt with a versatile fit.',
            imageUrl: '',
            rating: 0,
            reviewCount: 0,
            isActive: true,
            isDemoData: true,
            colors: ['White', 'Light Blue'],
            sizes: ['S', 'M', 'L', 'XL'],
            stockBySize: {'M': 3, 'L': 2},
            brand: 'Premium',
            tags: ['formal', 'office'],
          ),
          Product(
            id: 'demo-hoodie-grey',
            name: 'Hoodie Grey',
            price: 1299,
            mrp: 1899,
            category: GarmentCategory.hoodies,
            description: 'A soft hoodie with an easy everyday silhouette.',
            imageUrl: '',
            rating: 0,
            reviewCount: 0,
            isActive: true,
            isDemoData: true,
            colors: ['Grey', 'Black', 'Charcoal'],
            sizes: ['S', 'M', 'L', 'XL', 'XXL'],
            stockBySize: {'M': 7, 'L': 6},
            brand: 'SmartWear',
            tags: ['casual', 'comfort'],
            isFeatured: true,
          ),
          Product(
            id: 'demo-polo-red',
            name: 'Polo Red',
            price: 749,
            category: GarmentCategory.trousers,
            description: 'A polished polo for casual and active days.',
            imageUrl: '',
            rating: 0,
            reviewCount: 0,
            isActive: true,
            isDemoData: true,
            colors: ['Red', 'Navy', 'Maroon'],
            sizes: ['M', 'L', 'XL'],
            stockBySize: {'M': 4, 'L': 3},
            brand: 'SmartWear',
            tags: ['casual', 'sport'],
          ),
          Product(
            id: 'demo-blazer-black',
            name: 'Blazer Black',
            price: 2499,
            mrp: 3499,
            category: GarmentCategory.jackets,
            description: 'A structured blazer for sharp formal dressing.',
            imageUrl: '',
            rating: 0,
            reviewCount: 0,
            isActive: true,
            isDemoData: true,
            colors: ['Black', 'Navy'],
            sizes: ['M', 'L', 'XL'],
            stockBySize: {'M': 2, 'L': 1},
            brand: 'Premium',
            tags: ['formal', 'office'],
          ),
          Product(
            id: 'demo-tank-crop-black',
            name: 'Tank Crop Black',
            price: 449,
            category: GarmentCategory.tshirts,
            description: 'A lightweight cropped tank for warm days.',
            imageUrl: '',
            rating: 0,
            reviewCount: 0,
            isActive: true,
            isDemoData: true,
            colors: ['Black', 'White', 'Red'],
            sizes: ['XS', 'S', 'M', 'L'],
            stockBySize: {'S': 8, 'M': 6},
            brand: 'SmartWear',
            tags: ['casual', 'summer'],
          ),
          Product(
            id: 'demo-linen-shirt-beige',
            name: 'Linen Shirt Beige',
            price: 899,
            category: GarmentCategory.dresses,
            description: 'A breathable linen shirt with a relaxed drape.',
            imageUrl: '',
            rating: 0,
            reviewCount: 0,
            isActive: true,
            isDemoData: true,
            colors: ['Beige', 'Khaki'],
            sizes: ['S', 'M', 'L', 'XL'],
            stockBySize: {'M': 5, 'L': 4},
            brand: 'SmartWear',
            tags: ['casual', 'summer'],
          ),
          Product(
            id: 'demo-sweatshirt-navy',
            name: 'Sweatshirt Navy',
            price: 999,
            mrp: 1399,
            category: GarmentCategory.hoodies,
            description: 'A comfortable sweatshirt for cooler days.',
            imageUrl: '',
            rating: 0,
            reviewCount: 0,
            isActive: true,
            isDemoData: true,
            colors: ['Navy', 'Black', 'Grey'],
            sizes: ['S', 'M', 'L', 'XL'],
            stockBySize: {'M': 6, 'L': 5},
            brand: 'SmartWear',
            tags: ['casual', 'trending'],
            isFeatured: true,
          ),
          Product(
            id: 'demo-oxford-button-down',
            name: 'Oxford Button-Down',
            price: 1199,
            category: GarmentCategory.shirts,
            description: 'A crisp Oxford shirt for polished everyday looks.',
            imageUrl: '',
            rating: 0,
            reviewCount: 0,
            isActive: true,
            isDemoData: true,
            colors: ['White', 'Blue'],
            sizes: ['M', 'L', 'XL'],
            stockBySize: {'M': 3, 'L': 2},
            brand: 'Premium',
            tags: ['formal', 'office'],
          ),
          Product(
            id: 'demo-vest-quilted',
            name: 'Vest Quilted',
            price: 1499,
            category: GarmentCategory.cargoPants,
            description:
                'A quilted vest for comfortable cold-weather layering.',
            imageUrl: '',
            rating: 0,
            reviewCount: 0,
            isActive: true,
            isDemoData: true,
            colors: ['Black', 'Navy', 'Olive'],
            sizes: ['S', 'M', 'L', 'XL'],
            stockBySize: {'M': 4, 'L': 3},
            brand: 'SmartWear',
            tags: ['casual', 'winter'],
          ),
          _detailedDemoProduct(
            id: 'detail-demo-oversized-tee',
            name: 'Relaxed Day Tee',
            price: 699,
            mrp: 999,
            category: GarmentCategory.tshirts,
            image: _demoTeeImage,
            brand: 'ThreadTide',
            gender: 'unisex',
            subCategory: 'Oversized',
            material: '100% Cotton',
            fit: 'Oversized',
            pattern: 'Solid',
            sleeveLength: 'Half',
            neckType: 'Round',
            occasion: const ['Casual', 'Sports'],
            highlight: 'Breathable mid-weight cotton',
            length: 'Hip length',
            closure: 'Pullover',
            featured: true,
          ),
          _detailedDemoProduct(
            id: 'detail-demo-linen-shirt',
            name: 'Breeze Linen Shirt',
            price: 1299,
            mrp: 1799,
            category: GarmentCategory.shirts,
            image: _demoShirtImage,
            brand: 'FormFoundry',
            gender: 'men',
            subCategory: 'Linen',
            material: '55% Linen, 45% Cotton',
            fit: 'Relaxed',
            pattern: 'Striped',
            sleeveLength: 'Full',
            neckType: 'Collar',
            occasion: const ['Casual', 'Office'],
            highlight: 'Lightweight textured weave',
            length: 'Regular',
            closure: 'Button front',
            featured: true,
          ),
          _detailedDemoProduct(
            id: 'detail-demo-cargo-denim',
            name: 'Utility Cargo Jeans',
            price: 1599,
            mrp: 2199,
            category: GarmentCategory.jeans,
            image: _demoTrousersImage,
            brand: 'Northloop',
            gender: 'men',
            subCategory: 'Cargo',
            material: '98% Cotton, 2% Elastane',
            fit: 'Relaxed',
            pattern: 'Solid',
            sleeveLength: 'Not applicable',
            neckType: 'Not applicable',
            occasion: const ['Casual'],
            highlight: 'Multiple utility pockets',
            length: 'Full length',
            closure: 'Zip fly',
            featured: false,
          ),
          _detailedDemoProduct(
            id: 'detail-demo-straight-trouser',
            name: 'Everyday Straight Trousers',
            price: 1399,
            mrp: 1899,
            category: GarmentCategory.trousers,
            image: _demoTrousersImage,
            brand: 'Dayform Studio',
            gender: 'women',
            subCategory: 'Straight fit',
            material: 'Cotton twill',
            fit: 'Regular',
            pattern: 'Solid',
            sleeveLength: 'Not applicable',
            neckType: 'Not applicable',
            occasion: const ['Office', 'Casual'],
            highlight: 'Comfort stretch waistband',
            length: 'Ankle length',
            closure: 'Button and zip',
            featured: false,
          ),
          _detailedDemoProduct(
            id: 'detail-demo-midi-dress',
            name: 'Weekend Midi Dress',
            price: 1699,
            mrp: 2299,
            category: GarmentCategory.dresses,
            image: _demoDressImage,
            brand: 'SoftShape',
            gender: 'women',
            subCategory: 'Midi',
            material: 'Viscose blend',
            fit: 'Relaxed',
            pattern: 'Printed',
            sleeveLength: 'Half',
            neckType: 'V-neck',
            occasion: const ['Party', 'Casual'],
            highlight: 'Soft drape with a lined bodice',
            length: 'Midi',
            closure: 'Concealed side zip',
            featured: true,
          ),
          _detailedDemoProduct(
            id: 'detail-demo-fleece-hoodie',
            name: 'Cloud Fleece Hoodie',
            price: 1499,
            mrp: 1999,
            category: GarmentCategory.hoodies,
            image: _demoHoodieImage,
            brand: 'Pebble Works',
            gender: 'unisex',
            subCategory: 'Fleece',
            material: 'Cotton-rich fleece',
            fit: 'Relaxed',
            pattern: 'Solid',
            sleeveLength: 'Full',
            neckType: 'Not applicable',
            occasion: const ['Casual', 'Sports'],
            highlight: 'Brushed interior for extra softness',
            length: 'Hip length',
            closure: 'Pullover',
            featured: false,
          ),
          _detailedDemoProduct(
            id: 'detail-demo-light-jacket',
            name: 'Layered Day Jacket',
            price: 2299,
            mrp: 2999,
            category: GarmentCategory.jackets,
            image: _demoBlazerImage,
            brand: 'Field Assembly',
            gender: 'men',
            subCategory: 'Lightweight',
            material: 'Cotton canvas',
            fit: 'Regular',
            pattern: 'Solid',
            sleeveLength: 'Full',
            neckType: 'Collar',
            occasion: const ['Casual', 'Office'],
            highlight: 'Lightweight layer with secure pockets',
            length: 'Regular',
            closure: 'Button front',
            featured: false,
          ),
          _detailedDemoProduct(
            id: 'detail-demo-knit-polo',
            name: 'Soft Knit Polo',
            price: 899,
            mrp: 1299,
            category: GarmentCategory.tshirts,
            image: _demoPoloImage,
            brand: 'ThreadTide',
            gender: 'men',
            subCategory: 'Polo',
            material: 'Cotton pique',
            fit: 'Slim',
            pattern: 'Striped',
            sleeveLength: 'Half',
            neckType: 'Collar',
            occasion: const ['Casual', 'Office'],
            highlight: 'Textured knit with a soft collar',
            length: 'Regular',
            closure: 'Two-button placket',
            featured: false,
          ),
          _detailedDemoProduct(
            id: 'detail-demo-rib-tank',
            name: 'Ribbed Layering Tank',
            price: 549,
            mrp: 799,
            category: GarmentCategory.tshirts,
            image: _demoTankImage,
            brand: 'SoftShape',
            gender: 'women',
            subCategory: 'Tank top',
            material: 'Cotton-modal rib',
            fit: 'Slim',
            pattern: 'Solid',
            sleeveLength: 'Sleeveless',
            neckType: 'Round',
            occasion: const ['Casual', 'Sports'],
            highlight: 'Stretch rib knit for easy layering',
            length: 'Waist length',
            closure: 'Pullover',
            featured: false,
          ),
          _detailedDemoProduct(
            id: 'detail-demo-checked-shirt',
            name: 'Weekend Check Shirt',
            price: 1199,
            mrp: 1599,
            category: GarmentCategory.shirts,
            image: _demoShirtImage,
            brand: 'Northloop',
            gender: 'unisex',
            subCategory: 'Casual shirt',
            material: '100% Cotton flannel',
            fit: 'Relaxed',
            pattern: 'Checked',
            sleeveLength: 'Full',
            neckType: 'Collar',
            occasion: const ['Casual', 'Festive'],
            highlight: 'Soft brushed cotton surface',
            length: 'Regular',
            closure: 'Button front',
            featured: false,
          ),
          _detailedDemoProduct(
            id: 'detail-demo-wide-trouser',
            name: 'Easy Wide-Leg Trouser',
            price: 1499,
            mrp: 1999,
            category: GarmentCategory.trousers,
            image: _demoTrousersImage,
            brand: 'Dayform Studio',
            gender: 'women',
            subCategory: 'Wide leg',
            material: 'Viscose-linen blend',
            fit: 'Relaxed',
            pattern: 'Solid',
            sleeveLength: 'Not applicable',
            neckType: 'Not applicable',
            occasion: const ['Office', 'Festive'],
            highlight: 'Flowing drape with an easy waist',
            length: 'Full length',
            closure: 'Elasticated waist',
            featured: false,
          ),
          _detailedDemoProduct(
            id: 'detail-demo-embroidered-hoodie',
            name: 'Quiet Detail Sweatshirt',
            price: 1399,
            mrp: 1899,
            category: GarmentCategory.hoodies,
            image: _demoHoodieImage,
            brand: 'Pebble Works',
            gender: 'unisex',
            subCategory: 'Crew neck',
            material: 'Cotton-rich French terry',
            fit: 'Regular',
            pattern: 'Embroidered',
            sleeveLength: 'Full',
            neckType: 'Round',
            occasion: const ['Casual', 'Festive'],
            highlight: 'Small tonal embroidered detail',
            length: 'Hip length',
            closure: 'Pullover',
            featured: false,
          ),
        ]
        .map(
          (product) => product.copyWith(
            tryOnCategory: product.category.modelCategory,
            tryOnGarmentPhotoType: 'model',
            tryOnSteps: 20,
          ),
        )
        .toList();
