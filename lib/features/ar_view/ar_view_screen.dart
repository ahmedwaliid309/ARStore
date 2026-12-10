// ══════════════════════════════════════════════════════════
//  الشاشة    : AR View (الواقع المعزز)
//  المسؤول   : أحمد وليد
//  الـ Branch  : feature/ar-view
//  الملف     : lib/features/ar_view/ar_view_screen.dart
// ══════════════════════════════════════════════════════════
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';

import 'package:decora/core/theme/app_colors.dart';
import 'package:decora/data/models/product.dart';
import 'package:decora/data/product_repository.dart';
import 'package:decora/providers/cart_provider.dart';

import 'ar_camera_view.dart';
import 'ar_service.dart';
import 'room_photo_view.dart';

class ArViewScreen extends StatefulWidget {
  final String productId;

  const ArViewScreen({super.key, required this.productId});

  @override
  State<ArViewScreen> createState() => _ArViewScreenState();
}

class _ArViewScreenState extends State<ArViewScreen> {
  ARStatus? status;
  bool loading = true;

  Product? _product;

  /// رابط (https) أو مسار asset للموديل بتاع المنتج ده
  String _modelPath = '';

  /// null = مفيش مشكلة
  String? _productError;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    setState(() {
      loading = true;
      _productError = null;
    });

    // بنشغل الاتنين مع بعض
    await Future.wait([_loadProduct(), _checkAr()]);

    if (!mounted) return;
    setState(() => loading = false);
  }

  Future<void> _loadProduct() async {
    try {
      final repo = context.read<ProductRepository>();
      final product = await repo.byId(widget.productId);

      if (product == null) {
        _productError = 'This product is currently unavailable.';
        return;
      }

      _product = product;
      // ⚠️ لو اسم حقل الموديل في Product مختلف، غيّر السطر ده بس
      _modelPath = (product.modelUrl ?? '')
          .trim()
          .replaceFirst('https://decora-ae6a4.web.app/', 'assets/');
    } catch (_) {
      _productError = 'Could not load this product.';
    }
  }

  Future<void> _checkAr() async {
    status = await ARService.checkAndRequestInstall();
  }

  Future<void> checkDevice() async {
    setState(() => loading = true);
    await _checkAr();
    if (!mounted) return;
    setState(() => loading = false);
  }

  void _addToCart() {
    final product = _product;
    if (product == null) return;
    context.read<CartProvider>().add(product, quantity: 1);
  }

  void openAR() {
    final product = _product;
    if (product == null || _modelPath.isEmpty) return;

    if (status == ARStatus.supported) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ArCameraView(
            modelPath: _modelPath,
            productId: product.id,
            productName: product.name,
            widthCm: product.widthCm,
            heightCm: product.heightCm,
            onAddToCart: _addToCart,
          ),
        ),
      );
      return;
    }

    String message;
    if (status == ARStatus.notSupported) {
      message = 'AR is not supported on this device. '
          'You can upload a photo of your room instead.';
    } else if (status == ARStatus.installDeclined) {
      message = 'Google Play Services for AR installation '
          'was cancelled. You can try again or upload a room photo.';
    } else {
      message = 'AR is currently unavailable. '
          'You can try again or upload a room photo.';
    }

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('AR Unavailable'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              openUpload();
            },
            child: const Text('Upload Room Photo'),
          ),
          if (status != ARStatus.notSupported)
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                checkDevice();
              },
              child: const Text('Try Again'),
            ),
        ],
      ),
    );
  }

  void openUpload() {
    final product = _product;
    if (product == null || _modelPath.isEmpty) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RoomPhotoView(
          modelPath: _modelPath,
          productId: product.id,
          productName: product.name,
          widthCm: product.widthCm,
          heightCm: product.heightCm,
          onAddToCart: _addToCart,
        ),
      ),
    );
  }

  String get statusTitle {
    switch (status) {
      case ARStatus.supported:
        return 'Your device supports ARCore';
      case ARStatus.notSupported:
        return 'ARCore is not supported';
      case ARStatus.installDeclined:
        return 'AR installation was cancelled';
      case ARStatus.error:
      case null:
        return 'AR is currently unavailable';
    }
  }

  String get statusDescription {
    switch (status) {
      case ARStatus.supported:
        return 'Google Play Services for AR is ready.';
      case ARStatus.notSupported:
        return 'Your device cannot run AR. You can upload a photo of your room instead.';
      case ARStatus.installDeclined:
        return 'You can try installing ARCore again or use a room photo.';
      case ARStatus.error:
      case null:
        return 'We could not check AR availability. You can try again or upload a room photo.';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // اسم المنتج في أول الصفحة
      appBar: AppBar(title: Text(_product?.name ?? 'AR Preview')),
      body: loading
          ? _loadingView()
          : _productError != null
          ? _errorView()
          : _content(),
    );
  }

  Widget _loadingView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(),
          SizedBox(height: 20.h),
          const Text('Checking AR availability...'),
        ],
      ),
    );
  }

  Widget _errorView() {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 70.w, color: AppColors.error),
            SizedBox(height: 20.h),
            Text(
              _productError!,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 24.h),
            ElevatedButton(
              onPressed: _init,
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _content() {
    final supported = status == ARStatus.supported;
    final hasModel = _modelPath.isNotEmpty;

    return Padding(
      padding: EdgeInsets.all(24.w),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            supported ? Icons.check_circle_outline : Icons.info_outline,
            size: 70.w,
            color: supported ? Colors.green : Colors.orange,
          ),
          SizedBox(height: 20.h),
          Text(
            statusTitle,
            style: TextStyle(fontSize: 21.sp, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 12.h),
          Text(statusDescription, textAlign: TextAlign.center),
          if (!hasModel) ...[
            SizedBox(height: 12.h),
            Text(
              'No 3D model is available for this product yet.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.error),
            ),
          ],
          SizedBox(height: 32.h),
          SizedBox(
            width: double.infinity,
            height: 52.h,
            child: ElevatedButton(
              onPressed: hasModel ? openAR : null,
              child: Text(supported ? 'Start AR' : 'Try AR'),
            ),
          ),
          SizedBox(height: 12.h),
          SizedBox(
            width: double.infinity,
            height: 52.h,
            child: OutlinedButton.icon(
              onPressed: hasModel ? openUpload : null,
              icon: const Icon(Icons.image),
              label: const Text('Upload Room Photo'),
            ),
          ),
        ],
      ),
    );
  }
}