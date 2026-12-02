import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'package:decora/data/models/product.dart';
import 'cart_provider.dart';

class AppOrder {
  const AppOrder({
    required this.id,
    required this.items,
    required this.total,
    required this.createdAt,
    this.status = 'Processing',
    this.address = const {},
    this.paymentMethod = '',
  });

  final String id;
  final List<CartItem> items;
  final double total;
  final DateTime createdAt;
  final String status;
  final Map<String, String> address;
  final String paymentMethod;
}

/// الطلبات. المسؤول: السيد (Checkout بيسجّل الطلب) ووليد (شاشة السجل بتقرا).
/// الطلبات بتتكتب في Firestore (collection: orders) وبتتقرا منها بالـ userId.
/// الأسماء دي متفق عليها مع باقي التيم، متغيّرهاش من غير ما تبلّغ.
class OrdersProvider extends ChangeNotifier {
  final List<AppOrder> _orders = [];
  bool _loading = false;
  String? _error;

  List<AppOrder> get orders => List.unmodifiable(_orders);
  bool get loading => _loading;
  String? get error => _error;

  CollectionReference<Map<String, dynamic>> get _col =>
      FirebaseFirestore.instance.collection('orders');

  /// بيكتب الطلب في Firestore وبيرمي exception لو فشل (Checkout بيمسكه).
  Future<AppOrder> placeOrder({
    required List<CartItem> items,
    required double total,
    Map<String, String> address = const {},
    String paymentMethod = '',
    String? orderId,
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw StateError('Not signed in');

    final now = DateTime.now();
    final id = orderId ?? 'ORD-${now.millisecondsSinceEpoch}';

    final data = {
      'userId': uid,
      'items': [
        for (final i in items)
          {
            'productId': i.product.id,
            'name': i.product.name,
            'price': i.product.price,
            'category': i.product.category,
            'image': i.product.images.isEmpty ? '' : i.product.images.first,
            'quantity': i.quantity,
            'color': i.color,
          },
      ],
      'total': total,
      'status': 'Processing',
      'address': address,
      'paymentMethod': paymentMethod,
      'createdAt': FieldValue.serverTimestamp(),
    };

    // Transaction (not a plain set) so an offline attempt fails instead of
    // being queued and written later, and the same id makes a retry idempotent.
    final ref = _col.doc(id);
    await FirebaseFirestore.instance.runTransaction(
          (tx) async => tx.set(ref, data),
      timeout: const Duration(seconds: 10),
    );

    final order = AppOrder(
      id: id,
      items: List.of(items),
      total: total,
      createdAt: now,
      address: address,
      paymentMethod: paymentMethod,
    );
    _orders.insert(0, order);
    notifyListeners();
    return order;
  }

  /// بيجيب طلبات المستخدم الحالي. استدعيها في initState بتاع شاشة الطلبات.
  /// الاستعلام (where userId + orderBy createdAt) هيطلب Index في أول مرة:
  /// اضغط على اللينك اللي هيظهر في الـ Console.
  Future<void> loadOrders() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      _orders.clear();
      notifyListeners();
      return;
    }

    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final snap = await _col
          .where('userId', isEqualTo: uid)
          .orderBy('createdAt', descending: true)
          .get();
      _orders
        ..clear()
        ..addAll(snap.docs.map(_fromDoc));
    } catch (e) {
      _error = 'Couldn\'t load your orders. Try again.';
      debugPrint('loadOrders failed: $e');
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  AppOrder _fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? const <String, dynamic>{};
    final ts = m['createdAt'];
    return AppOrder(
      id: d.id,
      items: [
        for (final raw in (m['items'] as List? ?? const []))
          CartItem(
            product: Product(
              id: (raw['productId'] ?? '').toString(),
              name: raw['name'] as String? ?? '',
              price: (raw['price'] as num?)?.toDouble() ?? 0,
              category: raw['category'] as String? ?? '',
              images: (raw['image'] as String? ?? '').isEmpty
                  ? const []
                  : [raw['image'] as String],
            ),
            quantity: (raw['quantity'] as num?)?.toInt() ?? 1,
            color: raw['color'] as String?,
          ),
      ],
      total: (m['total'] as num?)?.toDouble() ?? 0,
      createdAt: ts is Timestamp ? ts.toDate() : DateTime.now(),
      status: m['status'] as String? ?? 'Processing',
      address: (m['address'] as Map?)?.map(
            (k, v) => MapEntry(k.toString(), v.toString()),
      ) ??
          const {},
      paymentMethod: m['paymentMethod'] as String? ?? '',
    );
  }

  /// لما المستخدم يعمل logout.
  void clear() {
    _orders.clear();
    notifyListeners();
  }
}