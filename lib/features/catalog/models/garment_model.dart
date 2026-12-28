enum GarmentCategory {
  tshirts('T-shirts', 'tshirts', 'tops'),
  shirts('Shirts', 'shirts', 'tops'),
  jeans('Jeans', 'jeans', 'bottoms'),
  trousers('Trousers', 'trousers', 'bottoms'),
  dresses('Dresses', 'dresses', 'one-pieces'),
  hoodies('Hoodies', 'hoodies', 'tops'),
  jackets('Jackets', 'jackets', 'tops'),
  cargoPants('Cargo pants', 'cargo-pants', 'bottoms');

  const GarmentCategory(this.label, this.key, this.modelCategory);

  final String label;
  final String key;
  final String modelCategory;

  static GarmentCategory? fromKey(String? key) {
    for (final category in values) {
      if (category.key == key) return category;
    }
    return null;
  }
}

class Garment {
  const Garment({
    required this.id,
    required this.name,
    required this.category,
    required this.assetPath,
    required this.description,
    this.colorName = '',
    this.imageUrl = '',
    this.cloudinaryPublicId = '',
    this.priceInr,
    this.rating = 0,
    this.reviewCount = 0,
    this.isDemoData = false,
    this.tryOnEnabled = false,
    this.tryOnCategory,
    this.tryOnGarmentPhotoType = 'model',
    this.tryOnSteps = 20,
  });

  final String id;
  final String name;
  final GarmentCategory category;
  final String assetPath;
  final String description;
  final String colorName;
  final String imageUrl;
  final String cloudinaryPublicId;
  final num? priceInr;
  final num rating;
  final int reviewCount;
  final bool isDemoData;
  final bool tryOnEnabled;
  final String? tryOnCategory;
  final String? tryOnGarmentPhotoType;
  final int? tryOnSteps;

  bool get hasTryOnImage =>
      imageUrl.isNotEmpty && cloudinaryPublicId.isNotEmpty;

  bool get hasTryOnSettings =>
      tryOnCategory != null &&
      tryOnGarmentPhotoType != null &&
      tryOnSteps != null;
}
