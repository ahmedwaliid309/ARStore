import 'package:decora/core/router/app_router.dart';
import 'package:decora/core/theme/app_colors.dart';
import 'package:decora/core/theme/app_theme.dart';
import 'package:decora/core/widgets/product_card.dart';
import 'package:decora/data/models/product.dart';
import 'package:decora/providers/favorites_provider.dart';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  String selectedCategory = 'All';

  final List<String> categories = [
    'All',
    'Sofas',
    'Beds',
    'Tables',
    'Chairs',
  ];
  bool isSearchVisible = false;

  final TextEditingController searchController =
  TextEditingController();

  String searchQuery = '';
  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  List<Product> _filterProducts(List<Product> favorites) {
    var filteredProducts = favorites;

    // Category Filter
    if (selectedCategory != 'All') {
      filteredProducts = filteredProducts.where((product) {
        return product.category.toLowerCase() ==
            selectedCategory.toLowerCase();
      }).toList();
    }

    // Search Filter
    if (searchQuery.isNotEmpty) {
      filteredProducts = filteredProducts.where((product) {
        return product.name.toLowerCase().contains(
          searchQuery.toLowerCase(),
        );
      }).toList();
    }

    return filteredProducts;
  }

  @override
  Widget build(BuildContext context) {
    final favoritesProvider = context.watch<FavoritesProvider>();

    final products = _filterProducts(favoritesProvider.items);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            SizedBox(height: 20.h),
            _buildCategories(),
            SizedBox(height: 20.h),
            Expanded(
              child: _buildContent(
                favoritesProvider,
                products,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Main Content
  Widget _buildContent(
      FavoritesProvider provider,
      List<Product> products,
      ) {
    if (provider.isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: AppColors.primary,
        ),
      );
    }

    if (provider.errorMessage != null) {
      return _buildErrorState(provider);
    }

    if (products.isEmpty) {
      return _buildEmptyState();
    }

    return _buildProductsGrid(products);
  }

  // Header
  Widget _buildHeader() {
    final favoritesCount =
        context.watch<FavoritesProvider>().items.length;

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: 20.w,
        vertical: 12.h,
      ),
      child: Row(
        children: [
          _buildHeaderButton(
            icon: Icons.chevron_left,
            onTap: () => context.go(AppRoutes.home),
          ),

          Expanded(
            child: isSearchVisible
                ? Padding(
              padding: EdgeInsets.symmetric(horizontal: 10.w),
              child: TextField(
                controller: searchController,
                autofocus: true,
                onChanged: (value) {
                  setState(() {
                    searchQuery = value;
                  });
                },
                decoration: InputDecoration(
                  hintText: 'Search favorites...',
                  border: InputBorder.none,
                  hintStyle: TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontSize: 14.sp,
                    color: AppColors.textSecondary,
                  ),
                ),
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 15.sp,
                  color: AppColors.textPrimary,
                ),
              ),
            )
                : Text(
              'Favorites',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 18.sp,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ),

            _buildHeaderButton(
              icon: isSearchVisible
                  ? Icons.close
                  : Icons.search,
              onTap: () {
                setState(() {
                  isSearchVisible = !isSearchVisible;

                  if (!isSearchVisible) {
                    searchController.clear();
                    searchQuery = '';
                  }
                });
              },
            )
        ],
      ),
    );
  }

  Widget _buildHeaderButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38.w,
        height: 38.w,
        decoration: const BoxDecoration(
          color: AppColors.surface,
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          size: 20.sp,
          color: AppColors.secondary,
        ),
      ),
    );
  }

  // Categories
  Widget _buildCategories() {
    return SizedBox(
      height: 34.h,
      child: ListView.separated(
        padding: EdgeInsets.symmetric(horizontal: 20.w),
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        separatorBuilder: (_, __) => SizedBox(width: 8.w),
        itemBuilder: (context, index) {
          final category = categories[index];
          final isSelected = selectedCategory == category;

          return GestureDetector(
            onTap: () {
              setState(() {
                selectedCategory = category;
              });
            },
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 14.w),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.primary
                    : AppColors.surface,
                borderRadius: BorderRadius.circular(20.r),
              ),
              child: Text(
                category,
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w500,
                  color: isSelected
                      ? AppColors.onPrimary
                      : AppColors.textPrimary,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // Products Grid
  Widget _buildProductsGrid(List<Product> products) {
    return GridView.builder(
      padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 20.h),
      itemCount: products.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12.w,
        mainAxisSpacing: 14.h,
        childAspectRatio: 0.72,
      ),
      itemBuilder: (context, index) {
        final product = products[index];

        return ProductCard(
          product: product,
          isFavorite: true,
          onTap: () {
            context.push(
              AppRoutes.productPath(product.id),
            );
          },
          onFavoriteTap: () {
            context.read<FavoritesProvider>().toggle(product);
          },
        );
      },
    );
  }

  // Empty State
  Widget _buildEmptyState() {
    final hasFavorites =
        context.read<FavoritesProvider>().items.isNotEmpty;

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.favorite_border,
            size: 55.sp,
            color: AppColors.secondary,
          ),
          SizedBox(height: 12.h),
          Text(
            hasFavorites
                ? 'No products in this category'
                : 'No products found',
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 20.sp,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  // Error State
  Widget _buildErrorState(FavoritesProvider provider) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            size: 55.sp,
            color: AppColors.error,
          ),
          SizedBox(height: 12.h),
          Text(
            'Something went wrong',
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 18.sp,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          SizedBox(height: 12.h),
          ElevatedButton(
            onPressed: () {
              provider.refresh();
            },
            child: const Text('Try Again'),
          ),
        ],
      ),
    );
  }
}