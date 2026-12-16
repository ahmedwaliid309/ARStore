import 'package:decora/core/widgets/product_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:decora/core/theme/app_colors.dart';
import 'package:decora/core/theme/app_theme.dart';
import 'package:provider/provider.dart';
import 'package:decora/providers/favorites_provider.dart';
import 'package:decora/providers/products_provider.dart';
import 'package:go_router/go_router.dart';
import 'package:decora/core/router/app_router.dart';
import 'package:decora/features/products/widgets/products_filter_sheet.dart';
import 'package:decora/providers/cart_provider.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({
    super.key,
    this.category,
    this.sectionTitle,
  });

  final String? category;
  final String? sectionTitle;
  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final TextEditingController searchController = TextEditingController();

  @override
  void initState() {
    super.initState();

    if (widget.category != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;

        context.read<ProductsProvider>().setCategory(widget.category!);
      });
    }
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> _openFilters() async {
    final productsProvider = context.read<ProductsProvider>();

    final result = await showModalBottomSheet<FilterOptions>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ProductsFilterSheet(
        productsProvider: productsProvider,
        categories: productsProvider.categories,
      ),
    );

    if (result != null && mounted) {
      productsProvider.applyFilters(
        min: result.minPrice,
        max: result.maxPrice,
        categories: result.categories,
        colors: result.colors,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final productsProvider = context.watch<ProductsProvider>();
    final favoritesProvider = context.watch<FavoritesProvider>();

    final products = productsProvider.filteredProducts;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
// App Bar
            Padding(
              padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 14.h),
              child: Row(
                children: [
                  _circleButton(
                    icon: Icons.arrow_back_ios_new,
                    onTap: () => Navigator.maybePop(context),
                  ),
                  Expanded(
                    child: Text(
                      'Shop',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 24.sp,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      _circleButton(
                        icon: Icons.shopping_cart_outlined,
                        onTap: () {
                          context.go(AppRoutes.cart);
                        },
                      ),

                      Positioned(
                        top: -4.h,
                        right: -4.w,
                        child: Consumer<CartProvider>(
                          builder: (context, cartProvider, child) {
                            final count = cartProvider.count;

                            return Container(
                              constraints: BoxConstraints(
                                minWidth: 17.w,
                                minHeight: 17.w,
                              ),
                              padding: EdgeInsets.symmetric(
                                horizontal: 4.w,
                              ),
                              alignment: Alignment.center,
                              decoration: const BoxDecoration(
                                color: AppColors.error,
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                count > 99 ? '99+' : count.toString(),
                                style: TextStyle(
                                  fontSize: 10.sp,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.surface,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

// Page Content
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.only(bottom: 20.h),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20.w),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
// Search Bar
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              height: 40.h,
                              padding: EdgeInsets.symmetric(
                                horizontal: 12.w,
                              ),
                              decoration: const BoxDecoration(),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: searchController,
                                      onChanged: (value) {
                                        productsProvider.search(value);
                                      },
                                      decoration: InputDecoration(
                                        prefixIcon: IconButton(
                                          onPressed: () {
                                            productsProvider.search(
                                              searchController.text,
                                            );
                                          },
                                          icon: Icon(
                                            Icons.search,
                                            size: 20.sp,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                        hintText: 'Search furniture',
                                        hintStyle: TextStyle(
                                          fontFamily: AppTheme.fontFamily,
                                          fontSize: 14.sp,
                                          color: AppColors.textSecondary,
                                        ),
                                        border: InputBorder.none,
                                        isDense: true,
                                      ),
                                      style: TextStyle(
                                        fontFamily: AppTheme.fontFamily,
                                        fontSize: 14.sp,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          SizedBox(width: 9.w),

// Filter Button
                          Container(
                            width: 40.w,
                            height: 40.h,
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(9.r),
                            ),
                            child: IconButton(
                              onPressed: _openFilters,
                              padding: EdgeInsets.zero,
                              icon: Icon(
                                Icons.tune,
                                color: AppColors.surface,
                                size: 19.sp,
                              ),
                            ),
                          ),
                        ],
                      ),

                      SizedBox(height: 14.h),

// Categories
                      SizedBox(
                        height: 27.h,
                        child: ListView.separated(
                          padding: EdgeInsets.zero,
                          scrollDirection: Axis.horizontal,
                          itemCount: productsProvider.categories.length,
                          separatorBuilder: (_, __) => SizedBox(width: 7.w),
                          itemBuilder: (context, index) {
                            final category = productsProvider.categories[index];

                            final isSelected =
                                productsProvider.selectedCategory == category;

                            return GestureDetector(
                              onTap: () {
                                productsProvider.setCategory(category);
                              },
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 12.w,
                                ),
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
                                    fontSize: 16.sp,
                                    fontWeight: FontWeight.w600,
                                    color: isSelected
                                        ? AppColors.surface
                                        : AppColors.textPrimary,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),

                      SizedBox(height: 17.h),

// Section Header
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          widget.sectionTitle ?? 'Featured',
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 20.sp,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        subtitle: Text(
                          '${products.length} Pieces',
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 14.sp,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),

                      SizedBox(height: 12.h),

// Products Grid / States
                      if (productsProvider.isLoading)
                        SizedBox(
                          height: 250.h,
                          child: const Center(
                            child: CircularProgressIndicator(),
                          ),
                        )
                      else if (productsProvider.errorMessage != null)
                        SizedBox(
                          height: 250.h,
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'Something went wrong',
                                  style: TextStyle(
                                    fontFamily: AppTheme.fontFamily,
                                    color: AppColors.error,
                                    fontSize: 14.sp,
                                  ),
                                ),
                                SizedBox(height: 10.h),
                                TextButton(
                                  onPressed: () {
                                    productsProvider.loadProducts();
                                  },
                                  child: const Text('Try Again'),
                                ),
                              ],
                            ),
                          ),
                        )
                      else if (products.isEmpty)
                        SizedBox(
                          height: 250.h,
                          child: Center(
                            child: Text(
                              'No products found',
                              style: TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 14.sp,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        )
                      else
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: products.length,
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12.w,
                            mainAxisSpacing: 14.h,
                            childAspectRatio: 0.72,
                          ),
                          itemBuilder: (context, index) {
                            final product = products[index];

                            return ProductCard(
                              product: product,
                              isFavorite:
                                  favoritesProvider.isFavorite(product.id),
                              onTap: () {
                                context.push(
                                  AppRoutes.productPath(product.id),
                                );
                              },
                              onFavoriteTap: () {
                                context
                                    .read<FavoritesProvider>()
                                    .toggle(product);
                              },
                            );
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _circleButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Container(
      width: 36.w,
      height: 36.w,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        shape: BoxShape.circle,
      ),
      child: IconButton(
        onPressed: onTap,
        padding: EdgeInsets.zero,
        icon: Icon(
          icon,
          size: 24.sp,
          color: AppColors.primary,
        ),
      ),
    );
  }
}
