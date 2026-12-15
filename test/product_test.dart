import 'package:flutter_test/flutter_test.dart';
import 'package:decora/data/models/product.dart';

void main() {
  test('fromJson uses defaults for missing fields', () {
    final p = Product.fromJson({'id': 1});
    expect(p.id, '1');
    expect(p.name, '');
    expect(p.price, 0);
    expect(p.images, isEmpty);
    expect(p.modelUrl, isNull);
    expect(p.isFeatured, false);
  });

  test('toJson -> fromJson round trip', () {
    const p = Product(
      id: '7', name: 'Sofa', price: 100.5, category: 'Sofas',
      widthCm: 210, heightCm: 85, depthCm: 92,
      colors: ['#9AA0A6'], modelUrl: 'https://x/y.glb', isFeatured: true,
    );
    final back = Product.fromJson(p.toJson());
    expect(back, p);
    expect(back.price, 100.5);
    expect(back.modelUrl, 'https://x/y.glb');
    expect(back.colors, ['#9AA0A6']);
    expect(back.isFeatured, true);
  });

  test('equality is by id', () {
    const a = Product(id: '1', name: 'A', price: 1, category: 'x');
    const b = Product(id: '1', name: 'B', price: 2, category: 'y');
    expect(a, b);
    expect(a.hashCode, b.hashCode);
  });
}