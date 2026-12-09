import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import 'package:decora/core/router/app_router.dart';
import 'package:decora/core/theme/app_colors.dart';

import 'ar_shots_store.dart';

enum ArUnit { cm, inch }

enum _MeasureChoice { cm, inch, hide }

/// الواجهة المشتركة بين شاشة الكاميرا وشاشة رفع صورة الأوضة:
/// X + اسم المنتج + تلميح + (تدوير / مسطرة / pause) + (صورة مصغرة / كاميرا / كارت)
/// حطها فوق الـ AR أو الصورة جوه Stack.
class ArOverlay extends StatelessWidget {
  const ArOverlay({
    super.key,
    required this.productName,
    required this.hint,
    required this.locked,
    required this.unit,
    required this.sizeLabel,
    required this.onClose,
    required this.onRotate,
    required this.onUnitChanged,
    required this.onToggleLock,
    required this.onCapture,
    required this.onAddToCart,
    this.topRight,
  });

  final String productName;
  final String hint;
  final bool locked;

  /// null = المقاس مخفي
  final ArUnit? unit;

  /// null = لسه مفيش موديل متحط
  final String? sizeLabel;

  final VoidCallback onClose;
  final VoidCallback onRotate;
  final ValueChanged<ArUnit?> onUnitChanged;
  final VoidCallback onToggleLock;
  final VoidCallback onCapture;
  final VoidCallback onAddToCart;

  /// زرار اختياري فوق يمين (مثلاً تغيير صورة الأوضة)
  final Widget? topRight;

  static const _midGreen = Color(0xFF4F7F69);
  static const _cream = Color(0xFFF1EBDD);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Stack(
        children: [
          _topBar(),
          _hint(),
          _sideButtons(),
          if (unit != null && sizeLabel != null) _sizeChip(),
          _bottomBar(context),
        ],
      ),
    );
  }

  Widget _circle({
    required IconData icon,
    required VoidCallback onTap,
    Color? bg,
    Color? fg,
    double size = 44,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size.w,
        height: size.w,
        decoration: BoxDecoration(
            color: bg ?? AppColors.surface, shape: BoxShape.circle),
        child: Icon(icon, color: fg ?? AppColors.primary, size: (size * 0.5).w),
      ),
    );
  }

  Widget _topBar() {
    return Positioned(
      top: 12.h,
      left: 16.w,
      right: 16.w,
      child: Row(
        children: [
          _circle(icon: Icons.close, onTap: onClose),
          SizedBox(width: 12.w),
          Flexible(
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(24.r),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 10.w,
                    height: 10.w,
                    decoration: const BoxDecoration(
                        color: _midGreen, shape: BoxShape.circle),
                  ),
                  SizedBox(width: 8.w),
                  Flexible(
                    child: Text(
                      productName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                        fontSize: 15.sp,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
          if (topRight != null) topRight!,
        ],
      ),
    );
  }

  Widget _hint() {
    return Positioned(
      top: 76.h,
      left: 0,
      right: 0,
      child: Center(
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 10.h),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.55),
            borderRadius: BorderRadius.circular(22.r),
          ),
          child: Text(
            hint,
            style: TextStyle(color: Colors.white, fontSize: 13.sp),
          ),
        ),
      ),
    );
  }

  Widget _sideButtons() {
    return Positioned(
      right: 16.w,
      top: 150.h,
      child: Column(
        children: [
          _circle(icon: Icons.rotate_right, onTap: onRotate),
          SizedBox(height: 12.h),
          // المسطرة: اختيار الوحدة (سم / إنش / إخفاء)
          // ملحوظة: PopupMenuButton مبينفذش onSelected لو القيمة null،
          // علشان كده "Hide" ليها قيمة صريحة (_MeasureChoice.hide)
          PopupMenuButton<_MeasureChoice>(
            tooltip: 'Measure',
            position: PopupMenuPosition.under,
            onSelected: (c) {
              switch (c) {
                case _MeasureChoice.cm:
                  onUnitChanged(ArUnit.cm);
                  break;
                case _MeasureChoice.inch:
                  onUnitChanged(ArUnit.inch);
                  break;
                case _MeasureChoice.hide:
                  onUnitChanged(null);
                  break;
              }
            },
            itemBuilder: (_) => [
              CheckedPopupMenuItem<_MeasureChoice>(
                value: _MeasureChoice.cm,
                checked: unit == ArUnit.cm,
                child: const Text('Centimeters (cm)'),
              ),
              CheckedPopupMenuItem<_MeasureChoice>(
                value: _MeasureChoice.inch,
                checked: unit == ArUnit.inch,
                child: const Text('Inches (in)'),
              ),
              const PopupMenuItem<_MeasureChoice>(
                value: _MeasureChoice.hide,
                child: Text('Hide size'),
              ),
            ],
            child: Container(
              width: 44.w,
              height: 44.w,
              decoration: BoxDecoration(
                color: unit != null ? AppColors.primary : AppColors.surface,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.straighten,
                size: 22.w,
                color: unit != null ? AppColors.onPrimary : AppColors.primary,
              ),
            ),
          ),
          SizedBox(height: 12.h),
          // pause: يقفل تحريك/تكبير/تدوير الموديل
          _circle(
            icon: locked ? Icons.play_arrow : Icons.pause,
            onTap: onToggleLock,
            bg: locked ? AppColors.primary : AppColors.surface,
            fg: locked ? AppColors.onPrimary : AppColors.primary,
          ),
        ],
      ),
    );
  }

  Widget _sizeChip() {
    return Positioned(
      top: 320.h,
      left: 0,
      right: 0,
      child: Center(
        child: GestureDetector(
          onTap: () =>
              onUnitChanged(unit == ArUnit.cm ? ArUnit.inch : ArUnit.cm),
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(20.r),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.straighten, color: AppColors.onPrimary, size: 16.w),
                SizedBox(width: 6.w),
                Text(
                  sizeLabel!,
                  style: TextStyle(
                    color: AppColors.onPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 14.sp,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _bottomBar(BuildContext context) {
    return Positioned(
      left: 24.w,
      right: 24.w,
      bottom: 24.h,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _thumbnail(context),
          GestureDetector(
            onTap: onCapture,
            child: Container(
              width: 78.w,
              height: 78.w,
              padding: EdgeInsets.all(5.w),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary,
                border: Border.all(color: _cream, width: 4.w),
              ),
              child: Container(
                decoration:
                const BoxDecoration(color: _cream, shape: BoxShape.circle),
                child: Icon(Icons.photo_camera_outlined,
                    color: AppColors.primary, size: 30.w),
              ),
            ),
          ),
          _circle(
            icon: Icons.shopping_cart_outlined,
            onTap: onAddToCart,
            bg: _midGreen,
            fg: Colors.white,
            size: 60,
          ),
        ],
      ),
    );
  }

  /// آخر لقطة + عدد اللقطات — بيفتح My AR Shots
  Widget _thumbnail(BuildContext context) {
    return ValueListenableBuilder<List<ArShot>>(
      valueListenable: ArShotsStore.instance.shots,
      builder: (context, shots, _) {
        return GestureDetector(
          onTap: () => context.push(AppRoutes.arShots),
          child: SizedBox(
            width: 68.w,
            height: 68.w,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16.r),
                    child: shots.isEmpty
                        ? Container(
                      color: AppColors.surface,
                      child: Icon(Icons.photo_library_outlined,
                          color: AppColors.primary, size: 26.w),
                    )
                        : Image.file(File(shots.first.file.path),
                        fit: BoxFit.cover),
                  ),
                ),
                if (shots.isNotEmpty)
                  Positioned(
                    top: -6.h,
                    right: -6.w,
                    child: Container(
                      padding:
                      EdgeInsets.symmetric(horizontal: 7.w, vertical: 3.h),
                      decoration: const BoxDecoration(
                          color: _cream, shape: BoxShape.circle),
                      child: Text(
                        '${shots.length}',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 12.sp,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}