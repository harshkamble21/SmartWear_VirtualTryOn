import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:virtual_try_on_ai/features/catalog/models/garment_model.dart';
import 'package:virtual_try_on_ai/features/catalog/models/product.dart';
import 'package:virtual_try_on_ai/features/catalog/repositories/product_repository.dart';

enum ProductSort {
  newest('Newest'),
  priceLow('Price: low to high'),
  priceHigh('Price: high to low'),
  discount('Best offers'),
  rating('Top rated');

  const ProductSort(this.label);
  final String label;
}

class ProductFilter {
  const ProductFilter({
    this.categories = const {},
    this.minPrice,
    this.maxPrice,
    this.sizes = const {},
    this.colors = const {},
    this.onlyInStock = false,
    this.onlyDiscounted = false,
    this.query = '',
  });

  final Set<GarmentCategory> categories;
  final double? minPrice;
  final double? maxPrice;
  final Set<String> sizes;
  final Set<String> colors;
  final bool onlyInStock;
  final bool onlyDiscounted;
  final String query;

  bool get isEmpty =>
      categories.isEmpty &&
      minPrice == null &&
      maxPrice == null &&
      sizes.isEmpty &&
      colors.isEmpty &&
      !onlyInStock &&
      !onlyDiscounted &&
      query.trim().isEmpty;

  int get activeCount =>
      categories.length +
      sizes.length +
      colors.length +
      (minPrice != null ? 1 : 0) +
      (maxPrice != null ? 1 : 0) +
      (onlyInStock ? 1 : 0) +
      (onlyDiscounted ? 1 : 0) +
      (query.trim().isNotEmpty ? 1 : 0);

  ProductFilter copyWith({
    Set<GarmentCategory>? categories,
    double? minPrice,
    double? maxPrice,
    Set<String>? sizes,
    Set<String>? colors,
    bool? onlyInStock,
    bool? onlyDiscounted,
    String? query,
    bool clearPrices = false,
  }) {
    return ProductFilter(
      categories: categories ?? this.categories,
      minPrice: clearPrices ? null : minPrice ?? this.minPrice,
      maxPrice: clearPrices ? null : maxPrice ?? this.maxPrice,
      sizes: sizes ?? this.sizes,
      colors: colors ?? this.colors,
      onlyInStock: onlyInStock ?? this.onlyInStock,
      onlyDiscounted: onlyDiscounted ?? this.onlyDiscounted,
      query: query ?? this.query,
    );
  }
}

List<Product> applyFilter(List<Product> products, ProductFilter filter) {
  return products.where((product) {
    final price = product.price.toDouble();
    final sizeMatch =
        filter.sizes.isEmpty ||
        filter.sizes.any((size) => product.sizes.contains(size));
    final colorMatch =
        filter.colors.isEmpty ||
        filter.colors.any((color) => product.colors.contains(color));
    return (filter.categories.isEmpty ||
            filter.categories.contains(product.category)) &&
        (filter.minPrice == null || price >= filter.minPrice!) &&
        (filter.maxPrice == null || price <= filter.maxPrice!) &&
        sizeMatch &&
        colorMatch &&
        (!filter.onlyInStock || product.inStock) &&
        (!filter.onlyDiscounted || product.effectiveDiscountPercent > 0) &&
        (filter.query.trim().isEmpty ||
            searchProducts([product], filter.query).isNotEmpty);
  }).toList();
}

List<Product> applySort(List<Product> products, ProductSort sort) {
  final result = [...products];
  result.sort((a, b) {
    switch (sort) {
      case ProductSort.newest:
        return (b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0))
            .compareTo(a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0));
      case ProductSort.priceLow:
        return a.price.compareTo(b.price);
      case ProductSort.priceHigh:
        return b.price.compareTo(a.price);
      case ProductSort.discount:
        return b.effectiveDiscountPercent.compareTo(a.effectiveDiscountPercent);
      case ProductSort.rating:
        return b.rating.compareTo(a.rating);
    }
  });
  return result;
}

List<Product> searchProducts(List<Product> products, String query) {
  final normalized = query.trim().toLowerCase();
  if (normalized.isEmpty) return [...products];
  final matches = products.where((product) {
    final haystack = [
      product.name,
      product.brand,
      ...product.tags,
      product.category.label,
    ].join(' ').toLowerCase();
    return haystack.contains(normalized);
  }).toList();
  matches.sort((a, b) {
    final aStarts = a.name.toLowerCase().startsWith(normalized);
    final bStarts = b.name.toLowerCase().startsWith(normalized);
    return (bStarts ? 1 : 0).compareTo(aStarts ? 1 : 0);
  });
  return matches;
}

List<Product> featuredProducts(List<Product> products) =>
    products.where((product) => product.isFeatured).toList();

List<Product> newArrivals(List<Product> products) =>
    applySort(products, ProductSort.newest);

List<Product> offerProducts(List<Product> products) => products
    .where((product) => product.effectiveDiscountPercent >= 20)
    .toList();

List<Product> relatedProducts(Product product, List<Product> products) =>
    products
        .where(
          (candidate) =>
              candidate.id != product.id &&
              candidate.category == product.category,
        )
        .toList();

final productByIdProvider = FutureProvider.family<Product?, String>((
  ref,
  id,
) async {
  final active = ref.watch(activeProductsProvider).value ?? const [];
  final cached = active.where((product) => product.id == id);
  if (cached.isNotEmpty) return cached.first;
  return ref.read(productRepositoryProvider).getProduct(id);
});
