import 'package:decora/data/seed_products.dart';
import 'package:decora/providers/products_provider.dart';
import 'package:decora/providers/settings_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'data/product_repository.dart';
import 'providers/auth_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/favorites_provider.dart';
import 'providers/orders_provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

// ⚠️ الملف ده بتاع وليد بس. كل الـ Providers متسجلة هنا من الأول،
// فمحدش يحتاج يعدّل فيه (ده بيمنع الـ Conflicts).

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // await seedProducts(overwriteExisting: true);
  final list = await ProductRepository().all();
debugPrint('PRODUCTS: ${list.length} | images: ${list.first.images}');
  runApp(
    MultiProvider(

      providers: [
    Provider<ProductRepository>(
    create: (_) => ProductRepository(),),
        ChangeNotifierProvider(
          create: (context) => ProductsProvider(
            context.read<ProductRepository>(),
          )..loadProducts(),
        ),
        Provider<ProductRepository>(create: (_) => ProductRepository()),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => FavoritesProvider()),
        ChangeNotifierProvider(create: (_) => OrdersProvider()),
        ChangeNotifierProvider(create: (_) => SettingsProvider()..load()),
      ],
      child: const DecoraApp(),
    ),
  );
}

class DecoraApp extends StatelessWidget {
  const DecoraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      // TODO(وليد): حجم الـ Frame في Figma (غيّره لو مختلف)
      designSize: const Size(390, 844),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        final isDark = context.watch<SettingsProvider>().darkMode;
        return MaterialApp.router(
          title: 'Decora',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
          // عربي RTL. لو التصميم إنجليزي: Locale('en') في الاتنين تحت.
          locale: const Locale('en'),
          supportedLocales: const [Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          routerConfig: AppRouter.router,
        );
      },
    );
  }
}