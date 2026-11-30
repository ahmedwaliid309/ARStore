import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:decora/data/models/product.dart';

class CartItem {
  CartItem({required this.product, this.quantity = 1});

  final Product product;
  int quantity;

  double get subtotal => product.price * quantity;
}

/// السلة. المسؤول: السيد.
/// محلية (مش في Firestore) ومتحفوظة على الجهاز بـ SharedPreferences،
/// فبتفضل موجودة بعد إغلاق التطبيق.
/// الأسماء دي متفق عليها مع باقي التيم، متغيّرهاش من غير ما تبلّغ.
class CartProvider extends ChangeNotifier {
  CartProvider() {
    _load();
  }

  static const _prefsKey = 'cart_items_v1';

  final List<CartItem> _items = [];

  // لو المستخدم عدّل السلة قبل ما التحميل من الجهاز يخلص،
  // منرجّعش البيانات القديمة فوق تعديله.
  bool _touched = false;
  bool _loading = true;

  /// true لحد ما السلة المحفوظة تترجّع من الجهاز.
  bool get loading => _loading;

  List<CartItem> get items => List.unmodifiable(_items);
  int get count => _items.fold(0, (sum, i) => sum + i.quantity);
  double get total => _items.fold(0, (sum, i) => sum + i.subtotal);
  bool get isEmpty => _items.isEmpty;

  void add(Product product, {int quantity = 1}) {
    _touched = true;
    final i = _items.indexWhere((e) => e.product.id == product.id);
    if (i >= 0) {
      _items[i].quantity += quantity;
    } else {
      _items.add(CartItem(product: product, quantity: quantity));
    }
    notifyListeners();
    _save();
  }

  void setQuantity(String productId, int quantity) {
    _touched = true;
    final i = _items.indexWhere((e) => e.product.id == productId);
    if (i < 0) return;
    if (quantity <= 0) {
      _items.removeAt(i);
    } else {
      _items[i].quantity = quantity;
    }
    notifyListeners();
    _save();
  }

  void remove(String productId) {
    _touched = true;
    _items.removeWhere((e) => e.product.id == productId);
    notifyListeners();
    _save();
  }

  void clear() {
    _touched = true;
    _items.clear();
    notifyListeners();
    _save();
  }

  // ───────────── التخزين المحلي ─────────────
  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw != null && !_touched) {
        final list = jsonDecode(raw) as List;
        for (final entry in list) {
          final m = Map<String, dynamic>.from(entry as Map);
          _items.add(
            CartItem(
              product: Product.fromJson(
                Map<String, dynamic>.from(m['product'] as Map),
              ),
              quantity: (m['quantity'] as num?)?.toInt() ?? 1,
            ),
          );
        }
      }
    } catch (e) {
      // بيانات تالفة أو مفيش تخزين: نبدأ بسلة فاضية.
      debugPrint('Cart restore failed: $e');
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_items.isEmpty) {
        await prefs.remove(_prefsKey);
        return;
      }
      await prefs.setString(
        _prefsKey,
        jsonEncode([
          for (final i in _items)
            {'product': i.product.toJson(), 'quantity': i.quantity},
        ]),
      );
    } catch (e) {
      debugPrint('Cart save failed: $e');
    }
  }
}