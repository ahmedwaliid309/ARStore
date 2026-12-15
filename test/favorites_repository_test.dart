import 'package:decora/data/models/favorite_repository.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:decora/data/models/product.dart';

void main() {
  late FavoritesRepository repo;
  const p = Product(id: '1', name: 'Sofa', price: 10, category: 'Sofas');

  setUp(() => repo = FavoritesRepository(firestore: FakeFirebaseFirestore()));

  test('add, get, remove', () async {
    await repo.addFavorite('u1', p);
    expect((await repo.getFavorites('u1')).map((x) => x.id), ['1']);
    await repo.removeFavorite('u1', '1');
    expect(await repo.getFavorites('u1'), isEmpty);
  });

  test('favorites are per-user', () async {
    await repo.addFavorite('u1', p);
    expect(await repo.getFavorites('u2'), isEmpty);
  });

  test('empty uid throws', () {
    expect(() => repo.getFavorites(''), throwsArgumentError);
  });
}