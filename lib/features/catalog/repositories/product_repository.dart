import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:virtual_try_on_ai/core/config/firebase_setup.dart';
import 'package:virtual_try_on_ai/features/auth/auth_repository.dart';
import 'package:virtual_try_on_ai/features/catalog/models/product.dart';

final productRepositoryProvider = Provider<ProductRepository>((ref) {
  return ProductRepository(
    firestore: FirebaseFirestore.instance,
    auth: FirebaseAuth.instance,
  );
});

final activeProductsProvider = StreamProvider<List<Product>>((ref) {
  if (!ref.watch(firebaseReadyProvider)) return Stream.value(const []);
  return ref.watch(productRepositoryProvider).watchActiveProducts();
});

final adminProductsProvider = StreamProvider<List<Product>>((ref) {
  if (!ref.watch(firebaseReadyProvider)) return Stream.value(const []);
  return ref.watch(productRepositoryProvider).watchAllProducts();
});

final adminAccessProvider = FutureProvider<bool>((ref) async {
  if (!ref.watch(firebaseReadyProvider)) return false;
  final session = await ref.watch(authSessionProvider.future);
  if (session == null) return false;
  return ref.watch(productRepositoryProvider).currentUserIsAdmin();
});

bool hasAdminClaim(Map<String, dynamic>? claims) => claims?['admin'] == true;

class ProductRepository {
  ProductRepository({required this.firestore, required this.auth});

  final FirebaseFirestore firestore;
  final FirebaseAuth auth;

  CollectionReference<Map<String, dynamic>> get _products =>
      firestore.collection('products');

  Stream<List<Product>> watchActiveProducts() => _products
      .where('isActive', isEqualTo: true)
      .snapshots()
      .map(_parseAndSort);

  Stream<List<Product>> watchAllProducts() =>
      _products.snapshots().map(_parseAndSort);

  List<Product> _parseAndSort(QuerySnapshot<Map<String, dynamic>> snapshot) {
    final products = <Product>[];
    for (final document in snapshot.docs) {
      try {
        products.add(Product.fromFirestore(document));
      } on FormatException catch (error, stackTrace) {
        debugPrint(
          'Skipping malformed product ${document.id}: $error\n$stackTrace',
        );
      }
    }
    products.sort(
      (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
    );
    return products;
  }

  Future<bool> currentUserIsAdmin() async {
    final user = auth.currentUser;
    if (user == null) return false;
    final token = await user.getIdTokenResult(true);
    return hasAdminClaim(token.claims);
  }

  Future<Product?> getProduct(String id) async {
    final snapshot = await _products.doc(id).get();
    if (!snapshot.exists || snapshot.data() == null) return null;
    return Product.fromMap(id: snapshot.id, data: snapshot.data()!);
  }

  Future<UserCredential> signInAdmin({
    required String email,
    required String password,
  }) =>
      auth.signInWithEmailAndPassword(email: email.trim(), password: password);

  Future<void> signOut() => auth.signOut();

  Future<String> createProduct(Product product) async {
    await auth.currentUser?.getIdToken(true);
    final reference = _products.doc();
    await reference.set(
      product.toFirestore(
        createdAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp(),
      ),
    );
    return reference.id;
  }

  Future<void> updateProduct(Product product) async {
    await auth.currentUser?.getIdToken(true);
    final updates = Map<String, Object>.from(
      product.toFirestore(
        createdAt: product.createdAt == null
            ? FieldValue.serverTimestamp()
            : Timestamp.fromDate(product.createdAt!),
        updatedAt: FieldValue.serverTimestamp(),
      ),
    );
    updates['mrp'] = product.mrp ?? FieldValue.delete();
    if (!product.tryOnEnabled) {
      updates['tryOnEnabled'] = FieldValue.delete();
      updates['tryOnCategory'] = FieldValue.delete();
      updates['tryOnGarmentPhotoType'] = FieldValue.delete();
      updates['tryOnSteps'] = FieldValue.delete();
    }
    await _products.doc(product.id).update(updates);
  }

  Future<void> setProductActive(Product product, bool isActive) async {
    await _products.doc(product.id).update({
      'isActive': isActive,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> setProductFeatured(Product product, bool isFeatured) async {
    await _products.doc(product.id).update({
      'isFeatured': isFeatured,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteProduct(String id) => _products.doc(id).delete();

  /// Duplicates a product creating `"<name> (copy)"` set as inactive.
  Future<String> duplicateProduct(Product product) async {
    final newRef = _products.doc();
    final duplicate = product.copyWith(
      id: newRef.id,
      name: '${product.name} (copy)',
      isActive: false,
    );
    await newRef.set(
      duplicate.toFirestore(
        createdAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp(),
      ),
    );
    return newRef.id;
  }

  /// Bulk activates or deactivates products in chunks of 400 or fewer.
  Future<void> bulkSetActive(List<String> productIds, bool isActive) async {
    if (productIds.isEmpty) return;
    const chunkSize = 400;
    for (var i = 0; i < productIds.length; i += chunkSize) {
      final chunk = productIds.sublist(
        i,
        i + chunkSize > productIds.length ? productIds.length : i + chunkSize,
      );
      final batch = firestore.batch();
      for (final id in chunk) {
        batch.update(_products.doc(id), {
          'isActive': isActive,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
    }
  }

  /// Bulk deletes demo products (strictly documents where `isDemoData == true`).
  Future<int> bulkDeleteDemoProducts(List<Product> productsToDelete) async {
    final demoIds = productsToDelete
        .where((p) => p.isDemoData)
        .map((p) => p.id)
        .toList();
    if (demoIds.isEmpty) return 0;

    const chunkSize = 400;
    var deleted = 0;
    for (var i = 0; i < demoIds.length; i += chunkSize) {
      final chunk = demoIds.sublist(
        i,
        i + chunkSize > demoIds.length ? demoIds.length : i + chunkSize,
      );
      final batch = firestore.batch();
      for (final id in chunk) {
        batch.delete(_products.doc(id));
      }
      await batch.commit();
      deleted += chunk.length;
    }
    return deleted;
  }
}
