// ══════════════════════════════════════════════════════════
//  الشاشة    : Product Details (تفاصيل المنتج)
//  المسؤول   : إيمان
//  الـ Branch  : feature/product-details
//  الملف     : lib/features/product_details/product_details_screen.dart
// ══════════════════════════════════════════════════════════
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:decora/core/router/app_router.dart';
import 'package:decora/core/theme/app_colors.dart';
import 'package:decora/core/utils/formatters.dart';
import 'package:decora/core/widgets/state_views.dart';
import 'package:decora/data/models/product.dart';
import 'package:decora/data/product_repository.dart';
import 'package:decora/providers/cart_provider.dart';
import 'package:decora/providers/favorites_provider.dart';

class ProductDetailsScreen extends StatefulWidget {
  const ProductDetailsScreen({super.key, required this.productId});

  final String productId;

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  Product? _product;
  bool loadingState = true;
  String? _error;
  bool isEmpty = false;
  int counter = 1;
  int selectedColorIndex = 0;
  String selectedSize = '2-seater';

  Future<void> _loadProduct() async {
    setState(() {
      loadingState = true;
      _error = null;
      isEmpty = false;
    });

    try {
      final repo = context.read<ProductRepository>();
      final product = await repo.byId(widget.productId);

      if (!mounted) return;

      if (product == null) {
        setState(() {
          isEmpty = true;
          loadingState = false;
        });
        return;
      }
      setState(() {
        _product = product;
        loadingState = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        loadingState = false;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _loadProduct();
  }

  void _goBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.home);
    }
  }

  /// صورة المنتج: asset محلي أو رابط http، ولو مفيش صورة بيعرض رسالة.
  Widget _buildImage(Product product) {
    const placeholder = Center(child: Text('No image available'));

    if (product.images.isEmpty) return placeholder;

    final src = product.images.first;

    if (src.startsWith('http')) {
      return Image.network(
        src,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => placeholder,
      );
    }

    return Image.asset(
      src,
      width: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => placeholder,
    );
  }

  Widget _divider() {
    return Container(
      width: double.infinity,
      decoration: ShapeDecoration(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(
            color: AppColors.border,
            width: 0.5.w,
            strokeAlign: BorderSide.strokeAlignCenter,
          ),
        ),
      ),
    );
  }

  Widget _roundButton(
      {required IconData icon, required VoidCallback onPressed, Color? color}) {
    return IconButton(
      style: IconButton.styleFrom(
        backgroundColor: AppColors.surface,
        side: BorderSide(color: AppColors.border, width: 1.w),
        fixedSize: Size(40.w, 40.w),
        padding: EdgeInsets.zero,
      ),
      onPressed: onPressed,
      icon: Icon(icon, size: 23.34.w, color: color),
    );
  }

  Widget _sizeChip(String value, String label) {
    final isSelected = selectedSize == value;
    return GestureDetector(
      onTap: () => setState(() => selectedSize = value),
      child: Container(
        width: 142.w,
        height: 36.h,
        padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(20.r),
          border: isSelected
              ? const Border.fromBorderSide(BorderSide.none)
              : Border.all(color: AppColors.border, width: 1.w),
        ),
        child: Center(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isSelected ? AppColors.surface : AppColors.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }

  Widget _dimBox(String label, double valueCm) {
    return Expanded(
      child: Container(
        height: 66.h,
        padding: EdgeInsets.all(12.w),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14.r),
          color: AppColors.background,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.center,
          spacing: 1.h,
          children: [
            Text(
              label,
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 11,
                fontWeight: FontWeight.w400,
              ),
            ),
            Text(
              '${valueCm.round()} cm',
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isFavorite = _product != null &&
        context.watch<FavoritesProvider>().isFavorite(_product!.id);

    return Scaffold(
      body: loadingState
          ? const LoadingView()
          : _error != null
              ? ErrorView(message: _error!, onRetry: _loadProduct)
              : isEmpty
                  ? EmptyView(
                      title: 'Product Not Found',
                      subtitle: 'This product is currently unavailable.',
                      actionLabel: 'Back',
                      onAction: () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go(AppRoutes.products);
                        }
                      },
                    )
                  : SafeArea(
                      child: Column(
                        children: [
                          Expanded(
                            child: Stack(
                              children: [
                                Stack(
                                  children: [
                                    // ───────────────────── image ─────────────────────
                                    Container(
                                      width: double.infinity,
                                      height: 315.h,
                                      decoration: const BoxDecoration(
                                        color: AppColors.background,
                                      ),
                                      child: _buildImage(_product!),
                                    ),

                                    // ───────────────── back, fav, share, AR ─────────────────
                                    Padding(
                                      padding: EdgeInsets.symmetric(
                                          horizontal: 24.w, vertical: 10.h),
                                      child: SizedBox(
                                        width: double.infinity,
                                        height: 300.h,
                                        child: Column(
                                          mainAxisSize: MainAxisSize.max,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.end,
                                          mainAxisAlignment:
                                              MainAxisAlignment.start,
                                          children: [
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                _roundButton(
                                                  icon: Icons
                                                      .arrow_back_ios_new_rounded,
                                                  onPressed: _goBack,
                                                ),
                                                Row(
                                                  children: [
                                                    _roundButton(
                                                      icon: isFavorite
                                                          ? Icons.favorite
                                                          : Icons
                                                              .favorite_border_outlined,
                                                      color: isFavorite
                                                          ? AppColors.error
                                                          : AppColors
                                                              .textPrimary,
                                                      onPressed: () => context
                                                          .read<
                                                              FavoritesProvider>()
                                                          .toggle(_product!),
                                                    ),
                                                    SizedBox(width: 8.w),
                                                    _roundButton(
                                                      icon:
                                                          Icons.share_outlined,
                                                      onPressed: () {},
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                            const Spacer(),
                                            if (_product!.modelUrl != null &&
                                                _product!
                                                    .modelUrl!.isNotEmpty) ...[
                                              SizedBox(
                                                width: 112.w,
                                                height: 34.h,
                                                child: ElevatedButton(
                                                  style:
                                                      ElevatedButton.styleFrom(
                                                    fixedSize:
                                                        Size(112.w, 34.h),
                                                    padding: EdgeInsets.zero,
                                                  ),
                                                  onPressed: () {
                                                    context.push(
                                                      AppRoutes.arPath(widget.productId),
                                                    );
                                                  },
                                                  child: Row(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .center,
                                                    children: [
                                                      Icon(
                                                          Icons
                                                              .view_in_ar_outlined,
                                                          size: 23.34.w),
                                                      SizedBox(width: 10.w),
                                                      Transform.translate(
                                                        offset:
                                                            Offset(0, 1.8.h),
                                                        child: Text(
                                                          'View in AR',
                                                          style: TextStyle(
                                                            fontSize: 12.sp,
                                                            fontWeight:
                                                                FontWeight.w700,
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ],
                                            SizedBox(height: 16.h),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),

                                // ───────────────────── details sheet ─────────────────────
                                Positioned(
                                  top: 305.h,
                                  left: 0,
                                  right: 0,
                                  bottom: 54.h,
                                  child: SingleChildScrollView(
                                    child: Container(
                                      padding: EdgeInsets.all(24.w),
                                      decoration: BoxDecoration(
                                        color: AppColors.surface,
                                        borderRadius: BorderRadius.only(
                                          topLeft: Radius.circular(24.r),
                                          topRight: Radius.circular(24.r),
                                        ),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisAlignment:
                                            MainAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.max,
                                        spacing: 16.h,
                                        children: [
                                          // ───────────── name, rating, description ─────────────
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                _product!.name,
                                                style: TextStyle(
                                                  color: AppColors.primary,
                                                  fontSize: 28.sp,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                              SizedBox(height: 3.h),
                                              Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment
                                                        .spaceBetween,
                                                children: [
                                                  Row(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment.start,
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .center,
                                                    spacing: 5.w,
                                                    children: [
                                                      Icon(Icons.star,
                                                          color: Colors.amber,
                                                          size: 20.w),
                                                      Text(
                                                        '4.8',
                                                        style: TextStyle(
                                                          color: AppColors
                                                              .textPrimary,
                                                          fontSize: 14.sp,
                                                          fontWeight:
                                                              FontWeight.w500,
                                                        ),
                                                      ),
                                                      Text(
                                                        '(126 reviews)',
                                                        style: TextStyle(
                                                          color: AppColors
                                                              .textSecondary,
                                                          fontSize: 14.sp,
                                                          fontWeight:
                                                              FontWeight.w500,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  Container(
                                                    padding:
                                                        EdgeInsets.symmetric(
                                                            horizontal: 8.w,
                                                            vertical: 3.h),
                                                    decoration: BoxDecoration(
                                                      color: AppColors.secondary
                                                          .withValues(
                                                              alpha: 0.1),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              10),
                                                    ),
                                                    child: Row(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      spacing: 4.w,
                                                      children: [
                                                        Icon(
                                                            Icons
                                                                .view_in_ar_outlined,
                                                            size: 12.w,
                                                            color: AppColors
                                                                .primary),
                                                        Text(
                                                          'AR ready',
                                                          style: TextStyle(
                                                            color: AppColors
                                                                .primary,
                                                            fontSize: 11,
                                                            fontWeight:
                                                                FontWeight.w600,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              SizedBox(height: 32.h),
                                              Text(
                                                _product!.description,
                                                style: TextStyle(
                                                  color:
                                                      AppColors.textSecondary,
                                                  fontSize: 13.sp,
                                                  fontWeight: FontWeight.w400,
                                                  height: 1.46,
                                                ),
                                              ),
                                            ],
                                          ),

                                          _divider(),

                                          // ───────────────────── colors ─────────────────────
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                spacing: 4.h,
                                                children: [
                                                  Text(
                                                    'Colors',
                                                    style: TextStyle(
                                                      color:
                                                          AppColors.textPrimary,
                                                      fontSize: 14,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                    ),
                                                  ),
                                                  Text(
                                                    'Sage',
                                                    style: TextStyle(
                                                      color: AppColors
                                                          .textSecondary,
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.w400,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              Row(
                                                spacing: 12.w,
                                                children: List.generate(
                                                  _product!.colors.length,
                                                  (index) {
                                                    final color = _product!
                                                        .colors[index]
                                                        .toColor();
                                                    final isSelected =
                                                        selectedColorIndex ==
                                                            index;
                                                    return GestureDetector(
                                                      onTap: () => setState(() =>
                                                          selectedColorIndex =
                                                              index),
                                                      child: Container(
                                                        width: 28.w,
                                                        height: 28.h,
                                                        clipBehavior:
                                                            Clip.antiAlias,
                                                        decoration:
                                                            BoxDecoration(
                                                          color: color,
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(
                                                                      14.r),
                                                          border: Border.all(
                                                              color: AppColors
                                                                  .background,
                                                              width: 2.71.w),
                                                          boxShadow: isSelected
                                                              ? [
                                                                  BoxShadow(
                                                                    color: AppColors
                                                                        .textPrimary,
                                                                    spreadRadius:
                                                                        1.5.r,
                                                                    blurRadius:
                                                                        0,
                                                                    offset: Offset
                                                                        .zero,
                                                                  ),
                                                                ]
                                                              : [],
                                                        ),
                                                      ),
                                                    );
                                                  },
                                                ),
                                              ),
                                            ],
                                          ),

                                          _divider(),

                                          // ─────────────── size + dimensions ───────────────
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Text(
                                                'Size',
                                                style: TextStyle(
                                                  color: AppColors.textPrimary,
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                              SizedBox(height: 16.h),
                                              if (_product!.category ==
                                                  'Sofas') ...[
                                                Row(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.center,
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.start,
                                                  spacing: 10.w,
                                                  children: [
                                                    _sizeChip('2-seater',
                                                        '2-seater · 160 cm'),
                                                    _sizeChip('3-seater',
                                                        '3-seater · 210 cm'),
                                                  ],
                                                ),
                                                SizedBox(height: 14.h),
                                              ],
                                              SizedBox(
                                                width: double.infinity,
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  mainAxisAlignment:
                                                      MainAxisAlignment
                                                          .spaceBetween,
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  spacing: 10.w,
                                                  children: [
                                                    _dimBox('Width',
                                                        _product!.widthCm),
                                                    _dimBox('Depth',
                                                        _product!.depthCm),
                                                    _dimBox('Height',
                                                        _product!.heightCm),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),

                                          _divider(),

                                          // ───────────────────── quantity ─────────────────────
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                spacing: 4.h,
                                                children: [
                                                  Text(
                                                    'Quantity',
                                                    style: TextStyle(
                                                      color:
                                                          AppColors.textPrimary,
                                                      fontSize: 14,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                    ),
                                                  ),
                                                  Text(
                                                    'In stock · ships in 3–5 days',
                                                    style: TextStyle(
                                                      color: AppColors
                                                          .textSecondary,
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.w400,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment
                                                        .spaceBetween,
                                                spacing: 8,
                                                children: [
                                                  SizedBox(
                                                    width: 26.w,
                                                    height: 26.w,
                                                    child: IconButton(
                                                      style:
                                                          IconButton.styleFrom(
                                                        backgroundColor:
                                                            AppColors.surface,
                                                        side: BorderSide(
                                                            color: AppColors
                                                                .border,
                                                            width: 0.8.w),
                                                        padding:
                                                            EdgeInsets.all(2.w),
                                                      ),
                                                      onPressed: () {
                                                        setState(() {
                                                          if (counter > 1)
                                                            counter--;
                                                        });
                                                      },
                                                      icon: Transform.translate(
                                                        offset: Offset(0, -7.h),
                                                        child: const Icon(
                                                          Icons
                                                              .minimize_rounded,
                                                          size: 23.34,
                                                          color: AppColors
                                                              .textPrimary,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                  Text(
                                                    counter.toString(),
                                                    textAlign: TextAlign.center,
                                                    style: TextStyle(
                                                      color:
                                                          AppColors.textPrimary,
                                                      fontSize: 16,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                    ),
                                                  ),
                                                  SizedBox(
                                                    width: 26.w,
                                                    height: 26.w,
                                                    child: IconButton(
                                                      style:
                                                          IconButton.styleFrom(
                                                        backgroundColor:
                                                            AppColors.primary,
                                                        padding:
                                                            EdgeInsets.all(2.w),
                                                      ),
                                                      onPressed: () => setState(
                                                          () => counter++),
                                                      icon: const Icon(
                                                        Icons.add,
                                                        size: 23.34,
                                                        color:
                                                            AppColors.surface,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),

                                // ─────────────── total price + add to cart ───────────────
                                Positioned(
                                  left: 0,
                                  right: 0,
                                  bottom: 0,
                                  child: Container(
                                    width: double.infinity,
                                    color: AppColors.surface,
                                    child: Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 24.w,
                                        vertical: 6.h,
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text(
                                                  'Total price',
                                                  style: TextStyle(
                                                    color: AppColors.textSecondary,
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w400,
                                                  ),
                                                ),
                                                SizedBox(height: 4.h),
                                                FittedBox(
                                                  fit: BoxFit.scaleDown,
                                                  alignment: Alignment.centerLeft,
                                                  child: Text(
                                                    Formatters.price(_product!.price * counter),
                                                    style: TextStyle(
                                                      color: AppColors.primary,
                                                      fontSize: 24,
                                                      fontWeight: FontWeight.w600,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          SizedBox(width: 10.w),
                                          Expanded(
                                            child: SizedBox(
                                              height: 54.h,
                                              child: ElevatedButton(
                                                onPressed: () {
                                                  context.read<CartProvider>().add(
                                                    _product!,
                                                    quantity: counter,
                                                  );

                                                  ScaffoldMessenger.of(context)
                                                    ..hideCurrentSnackBar()
                                                    ..showSnackBar(
                                                      const SnackBar(
                                                        content: Text('Added to cart'),
                                                      ),
                                                    );
                                                },
                                                child: FittedBox(
                                                  fit: BoxFit.scaleDown,
                                                  child: Row(
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      Icon(
                                                        Icons.shopping_cart_outlined,
                                                        size: 23.34.w,
                                                      ),
                                                      SizedBox(width: 10.w),
                                                      const Text(
                                                        'Add to cart',
                                                        textAlign: TextAlign.center,
                                                        style: TextStyle(
                                                          color: AppColors.surface,
                                                          fontSize: 18,
                                                          fontWeight: FontWeight.w600,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
    );
  }
}
