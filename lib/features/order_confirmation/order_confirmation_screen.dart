import 'package:cached_network_image/cached_network_image.dart';
import 'package:decora/core/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:decora/core/router/app_router.dart';
import 'package:decora/core/widgets/placeholder_screen.dart';
import 'package:decora/providers/orders_provider.dart';
import 'package:decora/features/cart/cart_screen.dart' show egpPrice;

class OrderConfirmationScreen extends StatelessWidget {
  const OrderConfirmationScreen({super.key, required this.orderId});

  final String orderId;

  // صورة مصغرة لمنتج واحد (نفس منطق ProductCard: لينك أو asset)
  Widget _thumb(String? src) {
    final placeholder = Container(
      color: Colors.grey.shade300,
      child: const Icon(Icons.chair_outlined, color: Colors.grey),
    );

    if (src == null || src.isEmpty) return placeholder;

    if (src.startsWith('http')) {
      return CachedNetworkImage(
        imageUrl: src,
        fit: BoxFit.cover,
        placeholder: (_, __) => placeholder,
        errorWidget: (_, __, ___) => placeholder,
      );
    }

    return Image.asset(
      src,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => placeholder,
    );
  }

  @override
  Widget build(BuildContext context) {
    // الطلب الحقيقي من OrdersProvider بالـ orderId
    final orders = context.watch<OrdersProvider>().orders;
    final order = orders.where((o) => o.id == orderId).firstOrNull;

    // ألوان وستايلات الكارت (زي التصميم)
    const labelColor = Color(0xFF7D8781); // رمادي مخضر للعناوين
    const valueColor = Color(0xFF1F2A25); // غامق للقيم
    const labelStyle = TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w400,
      color: labelColor,
    );
    const valueStyle = TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w500,
      color: valueColor,
    );
    final totalLabelStyle = TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w600,
      color: AppColors.primary,
    );
    final totalValueStyle = TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.w700,
      color: AppColors.primary,
    );

    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 70.0),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // الدايرة الكبيرة
                  Container(
                    height: 200,
                    width: 200,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(.2),
                      shape: BoxShape.circle,
                    ),
                  ),

                  // الدايرة الى ف النص
                  Container(
                    height: 150,
                    width: 150,
                    decoration: const BoxDecoration(
                      color: AppColors.secondary,
                      shape: BoxShape.circle,
                    ),
                  ),

                  // الدايرة الصغيرة
                  Container(
                    height: 100,
                    width: 100,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                  ),

                  // علامة الصح
                  const Icon(
                    Icons.check,
                    color: Colors.white,
                    size: 55,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            Column(
              children: [
                const Text(
                  ' Order confirmed !',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Text(
                  'Thank you,We’ll get your furniture ready \n for delivery.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w100,
                  ),
                ),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.only(left: 24.0, right: 24.0),
                  child: Stack(
                    children: [
                      // خلفية الكارت
                      Positioned(
                        child: Container(
                          height: 258,
                          decoration: BoxDecoration(
                            color: Colors.white, // كانت AppColors.surface
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),

                      // صور المنتجات اللي اختارها من السلة (بعددهم الحقيقي)
                      Positioned(
                        child: Padding(
                          padding: const EdgeInsets.only(
                              top: 14.0, left: 14.0, right: 14.0),
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                for (final item in order?.items ?? const [])
                                  Padding(
                                    padding:
                                    const EdgeInsets.only(right: 12.0),
                                    child: Container(
                                      height: 70,
                                      width: 70,
                                      clipBehavior: Clip.antiAlias,
                                      decoration: BoxDecoration(
                                        color: const Color(
                                            0xFFEFEBDF), // كانت Colors.grey.shade300
                                        borderRadius:
                                        BorderRadius.circular(10),
                                      ),
                                      child: _thumb(
                                        item.product.images.isEmpty
                                            ? null
                                            : item.product.images.first,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      // الخط الفاصل
                      Positioned(
                        child: Padding(
                          padding: const EdgeInsets.only(
                              left: 16.0, right: 16.0, top: 14),
                          child: Image.asset(
                            'assets/images/Line 13.png',
                            height: 180,
                          ),
                        ),
                      ),

                      // تفاصيل الطلب
                      Positioned(
                        left: 0,
                        right: 0,
                        child: Padding(
                          padding: const EdgeInsets.only(
                              top: 120.0, left: 12.0, right: 12.0),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('Order number',
                                      style: labelStyle),
                                  Text('#${order?.id ?? orderId}',
                                      style: valueStyle),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('Estimated delivery',
                                      style: labelStyle),
                                  Text(
                                    DateFormat('EEE, d MMM')
                                        .format(DateTime.now()),
                                    style: valueStyle,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('Payment', style: labelStyle),
                                  Text(order?.paymentMethod ?? '-',
                                      style: valueStyle),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('Total', style: totalLabelStyle),
                                  Text(egpPrice(order?.total ?? 0),
                                      style: totalValueStyle),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),
            Padding(
              padding: const EdgeInsets.only(left: 24.0, right: 24.0),
              child: Column(
                children: [
                  ElevatedButton(
                    onPressed: () => context.push(AppRoutes.orders),
                    child: const Text('View my orders'),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () => context.go(AppRoutes.home),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.surface,
                      foregroundColor: AppColors.primary,
                    ),
                    child: const Text('Continue shopping'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}