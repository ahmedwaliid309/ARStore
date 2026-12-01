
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

    return
      Scaffold(
        body:
        SingleChildScrollView(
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
              SizedBox(height: 20,),

              Column(
                children: [
                  Container(
                    child: Text(
                      ' Order confirmed !',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ), Container(
                    child:

                    Text( textAlign: TextAlign.center,
                      'Thank you,We’ll get your furniture ready \n for delivery.',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w100,

                      ),
                    ),
                  ),
                  SizedBox(height: 10,),
                  Padding(
                    padding: const EdgeInsets.only(left: 24.0, right: 24.0),
                    child:Stack(
                      children: [
                        Positioned(
                          child:  Container(
                            height: 258,

                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(10),
                            ),
                          )
                          ,
                        ),
                        Positioned(child: Padding(
                          padding: const EdgeInsets.only(top: 14.0 ,left: 14.0, right: 14.0),
                          // صور المنتجات اللي اختارها من السلة (بعددهم الحقيقي)
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                for (final item in order?.items ?? const [])
                                  Padding(
                                    padding: const EdgeInsets.only(right: 12.0),
                                    child: Container(
                                      height: 70,
                                      width: 70,
                                      clipBehavior: Clip.antiAlias,
                                      decoration: BoxDecoration(
                                        color: Colors.grey.shade300,
                                        borderRadius: BorderRadius.circular(10),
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

                        )),

                        Positioned(
                            child: Padding(
                              padding: const EdgeInsets.only(left: 16.0,  right: 16.0,top: 14),
                              child: Image.asset('assets/images/Line 13.png',height: 180,),
                            )),
                        Positioned(
                          left: 0,
                          right: 0,
                          child: Padding(
                            padding: const EdgeInsets.only(
                                top: 120.0, left: 12.0, right: 12.0),
                            child: Container(
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Order number',
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color:
                                          AppColors.primary.withOpacity(.5),
                                        ),
                                      ),
                                      Text(
                                        '#${order?.id ?? orderId}',
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color:
                                          AppColors.primary.withOpacity(.5),
                                        ),
                                      ),
                                    ],
                                  ),
                                  SizedBox(
                                    height: 12,
                                  ),
                                  Row(
                                    mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Estimated delivery',
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color:
                                          AppColors.primary.withOpacity(.5),
                                        ),
                                      ),
                                      Text(
                                        DateFormat('EEE, d MMM')
                                            .format(DateTime.now()),
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color:
                                          AppColors.primary.withOpacity(.5),
                                        ),
                                      ),
                                    ],
                                  ),
                                  SizedBox(
                                    height: 12,
                                  ),
                                  Row(
                                    mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Payment',
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color:
                                          AppColors.primary.withOpacity(.5),
                                        ),
                                      ),
                                      Text(
                                        order?.paymentMethod ?? '-',
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color:
                                          AppColors.primary.withOpacity(.5),
                                        ),
                                      ),
                                    ],
                                  ),
                                  SizedBox(
                                    height: 4,
                                  ),
                                  Row(
                                    mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Total',
                                        style: TextStyle(
                                            fontSize: 24,
                                            fontWeight: FontWeight.bold),
                                      ),
                                      Text(
                                        egpPrice(order?.total ?? 0),
                                        style: TextStyle(
                                            fontSize: 24,
                                            fontWeight: FontWeight.bold),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      ],
                    ),
                  )


                ],
              )
              ,
              SizedBox(height: 32,),
              Padding(
                padding: const EdgeInsets.only(left: 24.0, right: 24.0),
                child: Container(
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
                        child:  Text('Continue shopping'),

                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),


            ],
          ),
        ),
      );


  }
}