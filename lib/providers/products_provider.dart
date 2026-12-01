import 'package:flutter/material.dart';
import 'package:decora/data/models/product.dart';
import 'package:decora/data/product_repository.dart';

class ProductsProvider extends ChangeNotifier {
  final ProductRepository _repository;

  ProductsProvider(this._repository);

  // All Products
  List<Product> _products = [];

  List<Product> get products => _products;

  // Categories
  final List<String> categories = [
    'All',
    'Sofas',
    'Beds',
    'Tables',
    'Chairs',
    'Lighting',
  ];

  String selectedCategory = 'All';

  // Search
  String searchQuery = '';

  // Price Filter
  double minPrice = 0;
  double maxPrice = double.infinity;

  // Advanced Filters
  Set<String> selectedCategories = {'All'};
  Set<String> selectedColors = {};

  // Available Colors
  static const Map<String, String> colorHexValues = {
    'Beige': '#D8C5A5',
    'Green': '#71836D',
    'Brown': '#9B5945',
    'Black': '#252525',
    'White': '#ECEAE3',
  };

  // Loading & Error
  bool isLoading = false;
  String? errorMessage;

  // Load Products From Firestore
  Future<void> loadProducts() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      _products = await _repository.all();
    } catch (e) {
      errorMessage = e.toString();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  // Filtered Products
  List<Product> get filteredProducts {
    List<Product> result = List.from(_products);

    // Category Filter (Top Categories)
    if (selectedCategory != 'All') {
      result = result
          .where((product) => product.category == selectedCategory)
          .toList();
    }

    // Advanced Category Filter
    if (!selectedCategories.contains('All') &&
        selectedCategories.isNotEmpty) {
      result = result
          .where((product) =>
          selectedCategories.contains(product.category))
          .toList();
    }

    // Search Filter
    if (searchQuery.isNotEmpty) {
      result = result.where((product) {
        return product.name.toLowerCase().contains(searchQuery) ||
            product.category.toLowerCase().contains(searchQuery);
      }).toList();
    }

    // Price Filter
    result = result.where((product) {
      return product.price >= minPrice &&
          product.price <= maxPrice;
    }).toList();

    // Color Filter
    if (selectedColors.isNotEmpty) {
      final selectedHexColors = selectedColors
          .map((color) => colorHexValues[color]?.toUpperCase())
          .whereType<String>()
          .map(_normalizeColor)
          .toSet();

      result = result.where((product) {
        return product.colors.any((color) {
          final normalizedColor = _normalizeColor(color);

          return selectedHexColors.contains(normalizedColor) ||
              selectedColors.any(
                    (selected) =>
                selected.toLowerCase() == color.toLowerCase(),
              );
        });
      }).toList();
    }

    return result;
  }

  // Normalize HEX Colors
  String _normalizeColor(String color) {
    return color.replaceAll('#', '').trim().toUpperCase();
  }
  // Preview Filter Count (Without Applying Filters)
  int previewFilterCount({
    required double min,
    required double max,
    required Set<String> categories,
    required Set<String> colors,
  }) {
    List<Product> result = List.from(_products);

    // Search Filter
    if (searchQuery.isNotEmpty) {
      result = result.where((product) {
        return product.name.toLowerCase().contains(searchQuery) ||
            product.category.toLowerCase().contains(searchQuery);
      }).toList();
    }

    // Category Filter
    if (!categories.contains('All') && categories.isNotEmpty) {
      result = result
          .where((product) => categories.contains(product.category))
          .toList();
    }

    // Price Filter
    result = result.where((product) {
      return product.price >= min && product.price <= max;
    }).toList();

    // Color Filter
    if (colors.isNotEmpty) {
      final selectedHexColors = colors
          .map((color) => colorHexValues[color]?.toUpperCase())
          .whereType<String>()
          .map(_normalizeColor)
          .toSet();

      result = result.where((product) {
        return product.colors.any((color) {
          final normalizedColor = _normalizeColor(color);

          return selectedHexColors.contains(normalizedColor) ||
              colors.any(
                    (selected) => selected.toLowerCase() == color.toLowerCase(),
              );
        });
      }).toList();
    }

    return result.length;
  }

  // Apply Advanced Filters
  void applyFilters({
    required double min,
    required double max,
    required Set<String> categories,
    required Set<String> colors,
  }) {
    minPrice = min;
    maxPrice = max;
    selectedCategories = Set.from(categories);
    selectedColors = Set.from(colors);

    // Reset top category to avoid conflicting filters.
    selectedCategory = 'All';

    notifyListeners();
  }

  // Change Category
  void setCategory(String category) {
    selectedCategory = category;
    notifyListeners();
  }

  // Search Products
  void search(String query) {
    searchQuery = query.trim().toLowerCase();
    notifyListeners();
  }

  // Clear Search
  void clearSearch() {
    searchQuery = '';
    notifyListeners();
  }

  // Reset Filters
  void resetFilters() {
    selectedCategory = 'All';
    searchQuery = '';

    minPrice = 0;
    maxPrice = double.infinity;

    selectedCategories = {'All'};
    selectedColors.clear();

    notifyListeners();
  }
}