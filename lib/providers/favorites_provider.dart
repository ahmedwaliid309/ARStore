import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'package:decora/data/models/product.dart';
import 'package:decora/data/models/favorite_repository.dart';

class FavoritesProvider extends ChangeNotifier {
  final FavoritesRepository _repository;
  final FirebaseAuth _auth;

  FavoritesProvider({
    FavoritesRepository? repository,
    FirebaseAuth? auth,
  })  : _repository = repository ?? FavoritesRepository(),
        _auth = auth ?? FirebaseAuth.instance {
    _authSubscription = _auth.authStateChanges().listen(_onAuthChanged);

    _onAuthChanged(_auth.currentUser);
  }

  final List<Product> _items = [];

  StreamSubscription<User?>? _authSubscription;

  String? _currentUid;
  int _requestId = 0;

  bool _isLoading = false;
  String? _errorMessage;

  List<Product> get items => List.unmodifiable(_items);

  bool get isLoading => _isLoading;

  String? get errorMessage => _errorMessage;

  bool isFavorite(String productId) {
    return _items.any((product) => product.id == productId);
  }

  // Listen to login, logout, and account changes.
  Future<void> _onAuthChanged(User? user) async {
    final requestId = ++_requestId;

    _currentUid = user?.uid;

    _items.clear();
    _errorMessage = null;

    if (user == null) {
      _isLoading = false;
      notifyListeners();
      return;
    }

    _isLoading = true;
    notifyListeners();

    try {
      final favorites = await _repository.getFavorites(user.uid);

      // Ignore outdated requests if the account changed.
      if (requestId != _requestId) return;

      _items
        ..clear()
        ..addAll(favorites);
    } catch (e) {
      if (requestId != _requestId) return;

      _errorMessage = e.toString();
    } finally {
      if (requestId == _requestId) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  // Add or remove a favorite.
  void toggle(Product product) {
    final uid = _currentUid;

    if (uid == null || uid.isEmpty) return;

    final index = _items.indexWhere(
          (item) => item.id == product.id,
    );

    if (index != -1) {
      _items.removeAt(index);

      notifyListeners();

      unawaited(
        _removeFavorite(uid, product.id, product, index),
      );
    } else {
      _items.insert(0, product);

      notifyListeners();

      unawaited(
        _addFavorite(uid, product),
      );
    }
  }

  Future<void> _addFavorite(
      String uid,
      Product product,
      ) async {
    try {
      await _repository.addFavorite(uid, product);
    } catch (e) {
      if (_currentUid != uid) return;

      _items.removeWhere((item) => item.id == product.id);

      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> _removeFavorite(
      String uid,
      String productId,
      Product product,
      int oldIndex,
      ) async {
    try {
      await _repository.removeFavorite(uid, productId);
    } catch (e) {
      if (_currentUid != uid) return;

      _items.insert(
        oldIndex.clamp(0, _items.length),
        product,
      );

      _errorMessage = e.toString();
      notifyListeners();
    }
  }
  Future<void> refresh() async {
    final user = _auth.currentUser;
    await _onAuthChanged(user);
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }
}