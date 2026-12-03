import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:decora/data/models/product.dart';

class FavoritesRepository {
  final FirebaseFirestore _firestore;

  FavoritesRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  // Reference to the current user's favorites collection.
  CollectionReference<Map<String, dynamic>> _favoritesCollection(
      String uid,
      ) {
    if (uid.isEmpty) {
      throw ArgumentError('User ID cannot be empty.');
    }

    return _firestore
        .collection('users')
        .doc(uid)
        .collection('favorites');
  }

  // Get all favorites for a specific user.
  Future<List<Product>> getFavorites(String uid) async {
    final snapshot = await _favoritesCollection(uid).get();

    return snapshot.docs.map((doc) {
      return Product.fromJson({
        ...doc.data(),
        'id': doc.id,
      });
    }).toList();
  }

  // Add a product to favorites.
  Future<void> addFavorite(String uid, Product product) async {
    await _favoritesCollection(uid)
        .doc(product.id)
        .set(product.toJson());
  }

  // Remove a product from favorites.
  Future<void> removeFavorite(String uid, String productId) async {
    await _favoritesCollection(uid)
        .doc(productId)
        .delete();
  }
}