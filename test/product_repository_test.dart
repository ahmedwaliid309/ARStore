import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:decora/data/product_repository.dart';

void main() {
  late FakeFirebaseFirestore db;
  late ProductRepository repo;

  setUp(() async {
    db = FakeFirebaseFirestore();
    repo = ProductRepository(firestore: db);
    final col = db.collection('products');
    await col.doc('1').set({'name': 'Nordic Sofa', 'price': 100, 'category': 'Sofas', 'isFeatured': true});
    await col.doc('2').set({'name': 'Luna Bed', 'price': 200, 'category': 'Beds', 'isBestSeller': true});
    await col.doc('3').set({'name': 'Terra Table', 'price': 50, 'category': 'Tables'});
  });

  test('all returns every product', () async {
    expect((await repo.all()).length, 3);
  });

  test('byCategory filters', () async {
    final r = await repo.byCategory('Beds');
    expect(r.map((p) => p.id), ['2']);
  });

  test('featured and best sellers', () async {
    expect((await repo.getFeaturedProducts()).map((p) => p.id), ['1']);
    expect((await repo.getBestSellerProducts()).map((p) => p.id), ['2']);
  });

  test('search is case-insensitive on name and category', () async {
    expect((await repo.search('NORDIC')).length, 1);
    expect((await repo.search('tables')).length, 1);
    expect((await repo.search('  ')).length, 3);
    expect(await repo.search('zzz'), isEmpty);
  });

  test('byId returns product or null', () async {
    expect((await repo.byId('2'))?.name, 'Luna Bed');
    expect(await repo.byId('999'), isNull);
  });
}