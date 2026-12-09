import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import 'package:decora/core/router/app_router.dart';
import 'package:decora/core/theme/app_colors.dart';
import 'package:decora/core/widgets/state_views.dart';
import 'package:decora/features/ar_view/ar_shots_store.dart';
import 'package:decora/features/compare/compare.dart';

class MyArShotsScreen extends StatefulWidget {
  const MyArShotsScreen({super.key});

  @override
  State<MyArShotsScreen> createState() => _MyArShotsScreenState();
}

class _MyArShotsScreenState extends State<MyArShotsScreen> {
  final ArShotsStore _store = ArShotsStore.instance;
  bool _loading = true;
  bool _error = false;

  /// بنختار بمسار الملف (الصورة نفسها)
  final List<String> _selected = [];

  /// الصورة اللي معروضة حالياً طول ما الإصبع ضاغط عليها
  ArShot? _preview;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = false;
    });
    try {
      await _store.load();
      if (!mounted) return;
      setState(() => _loading = false);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = true;
      });
    }
  }

  /// ضغطة واحدة: اختار / الغي اختيار المنتج للمقارنة
  void _toggle(ArShot s) {
    final key = s.file.path;
    setState(() {
      if (_selected.contains(key)) {
        _selected.remove(key);
      } else if (_selected.length < 2) {
        _selected.add(key);
      }
    });
  }

  /// ضغطة مطولة: اعرض الصورة طول ما الإصبع ضاغط
  void _showPreview(ArShot s) {
    HapticFeedback.mediumImpact();
    setState(() => _preview = s);
  }

  /// أول ما الإصبع يتشال: اخفي الصورة
  void _hidePreview() {
    if (_preview == null) return;
    setState(() => _preview = null);
  }

  Future<void> _remove(ArShot s) async {
    _selected.remove(s.file.path);
    await _store.delete(s);
  }

  void _compare(List<ArShot> shots) {
    final picked = _selected
        .map((p) => shots.firstWhere((s) => s.file.path == p))
        .toList();
    final a = picked[0].productId;
    final b = picked[1].productId;
    if (a == null || b == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Can't compare these shots")),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => CompareScreen(idA: a, idB: b)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                CompareHeader(
                  title: 'My AR Shots',
                  onBack: () => Navigator.of(context).maybePop(),
                ),
                Expanded(child: _body()),
              ],
            ),
          ),
          if (_preview != null) _PreviewOverlay(shot: _preview!),
        ],
      ),
    );
  }

  Widget _body() {
    if (_loading) return const LoadingView();
    if (_error) {
      return ErrorView(message: "Couldn't load your AR shots", onRetry: _load);
    }

    return ValueListenableBuilder<List<ArShot>>(
      valueListenable: _store.shots,
      builder: (context, shots, _) {
        if (shots.isEmpty) {
          return EmptyView(
            icon: Icons.photo_library_outlined,
            title: 'No AR shots yet',
            subtitle: 'Place furniture in your room with AR to see it here',
            actionLabel: 'Browse products',
            onAction: () => context.go(AppRoutes.home),
          );
        }

        return Column(
          children: [
            Expanded(
              child: GridView.builder(
                padding: EdgeInsets.fromLTRB(24.w, 8.h, 24.w, 16.h),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12.h,
                  crossAxisSpacing: 12.w,
                  childAspectRatio: 0.8,
                ),
                itemCount: shots.length,
                itemBuilder: (_, i) {
                  final s = shots[i];
                  final index = _selected.indexOf(s.file.path);
                  final isSelected = index >= 0;
                  final dimmed = !isSelected && _selected.length == 2;
                  return _ShotTile(
                    shot: s,
                    order: isSelected ? index + 1 : null,
                    dimmed: dimmed,
                    onTap: dimmed ? null : () => _toggle(s),
                    onPreviewStart: () => _showPreview(s),
                    onPreviewEnd: _hidePreview,
                    onRemove: () => _remove(s),
                  );
                },
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(24.w, 0, 24.w, 16.h),
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  minimumSize: Size(double.infinity, 54.h),
                  disabledBackgroundColor: AppColors.textSecondary,
                  disabledForegroundColor: AppColors.surface,
                ),
                onPressed:
                    _selected.length == 2 ? () => _compare(shots) : null,
                child: const Text('Compare selected'),
              ),
            ),
          ],
        );
      },
    );
  }
}

// ───────────────────── عرض الصورة وقت الضغط المطول ─────────────────────
class _PreviewOverlay extends StatelessWidget {
  const _PreviewOverlay({required this.shot});

  final ArShot shot;

  @override
  Widget build(BuildContext context) {
    // IgnorePointer علشان الإصبع يفضل تابع للكارت ويحس بلحظة الرفع
    return Positioned.fill(
      child: IgnorePointer(
        child: Container(
          color: Colors.black.withOpacity(0.75),
          padding: EdgeInsets.all(24.w),
          alignment: Alignment.center,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18.r),
            child: Image.file(File(shot.file.path), fit: BoxFit.contain),
          ),
        ),
      ),
    );
  }
}

// ───────────────────────── كارت اللقطة ─────────────────────────
class _ShotTile extends StatelessWidget {
  const _ShotTile({
    required this.shot,
    required this.order,
    required this.dimmed,
    required this.onTap,
    required this.onPreviewStart,
    required this.onPreviewEnd,
    required this.onRemove,
  });

  final ArShot shot;
  final int? order;
  final bool dimmed;
  final VoidCallback? onTap;
  final VoidCallback onPreviewStart;
  final VoidCallback onPreviewEnd;
  final VoidCallback onRemove;

  String get _date {
    final d = shot.createdAt;
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final selected = order != null;

    return Opacity(
      opacity: dimmed ? 0.55 : 1,
      child: GestureDetector(
        onTap: onTap,
        onLongPressStart: (_) => onPreviewStart(),
        onLongPressEnd: (_) => onPreviewEnd(),
        onLongPressCancel: onPreviewEnd,
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18.r),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  children: [
                    ClipRRect(
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(16.r)),
                      child: SizedBox.expand(
                        child: Image.file(File(shot.file.path),
                            fit: BoxFit.cover),
                      ),
                    ),
                    if (selected)
                      Positioned(
                        top: 8.h,
                        left: 8.w,
                        child: Container(
                          width: 24.w,
                          height: 24.w,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '$order',
                            style: TextStyle(
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w700,
                              color: AppColors.onPrimary,
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      top: 8.h,
                      right: 8.w,
                      child: InkWell(
                        onTap: onRemove,
                        customBorder: const CircleBorder(),
                        child: Container(
                          width: 24.w,
                          height: 24.w,
                          decoration: const BoxDecoration(
                            color: AppColors.surface,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.delete_outline,
                            size: 14.sp,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(10.w, 6.h, 10.w, 8.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      shot.productName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 13.sp, fontWeight: FontWeight.w600),
                    ),
                    Text(
                      _date,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 11.sp, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}