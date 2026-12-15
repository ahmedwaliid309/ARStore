import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:decora/data/mock_products.dart';
import 'models/product.dart';

class ProductRepository {
  ProductRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  static const categories = ['Sofas', 'Beds', 'Tables', 'Chairs', 'Lighting'];

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('products');

  Product _fromDoc(DocumentSnapshot<Map<String, dynamic>> d) =>
      Product.fromJson({...d.data()!, 'id': d.id});

  // Get all products
  Future<List<Product>> all() async =>
      (await _col.get()).docs.map(_fromDoc).toList();

  // Get products by category
  Future<List<Product>> byCategory(String category) async =>
      (await _col.where('category', isEqualTo: category).get())
          .docs
          .map(_fromDoc)
          .toList();

  // Get Featured products
  Future<List<Product>> getFeaturedProducts() async =>
      (await _col.where('isFeatured', isEqualTo: true).get())
          .docs
          .map(_fromDoc)
          .toList();

  // Get Best Seller products
  Future<List<Product>> getBestSellerProducts() async =>
      (await _col.where('isBestSeller', isEqualTo: true).get())
          .docs
          .map(_fromDoc)
          .toList();

  // Search products
  Future<List<Product>> search(String query) async {
    final q = query.trim().toLowerCase();
    final list = await all();

    if (q.isEmpty) return list;

    return list
        .where((p) =>
    p.name.toLowerCase().contains(q) ||
        p.category.toLowerCase().contains(q))
        .toList();
  }

  // Get product by ID
  Future<Product?> byId(String id) async {
    final d = await _col.doc(id).get();
    return d.exists ? _fromDoc(d) : null;
  }
}