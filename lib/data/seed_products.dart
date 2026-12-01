
import 'package:cloud_firestore/cloud_firestore.dart';
import 'mock_products.dart';

Future<void> seedProducts({
Set<String> bestSellerIds = const {'1', '2', '3', '4', '5'},
bool overwriteExisting = false,
}) async {
final db = FirebaseFirestore.instance;
final collection = db.collection('products');
final batch = db.batch();

for (final product in MockProducts.all) {
final docRef = collection.doc(product.id);

final existingDoc = await docRef.get();

if (existingDoc.exists && !overwriteExisting) {
continue;
}

final data = product.toJson();

data['isFeatured'] = true;
data['isBestSeller'] = bestSellerIds.contains(product.id);

batch.set(docRef, data);
}

await batch.commit();
}
