import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:decora/core/router/app_router.dart';
import 'package:decora/core/theme/app_colors.dart';

class _NavItem {
  const _NavItem(this.icon, this.label, this.branch);

  final IconData icon;
  final String label;

  /// رقم الـ Branch في app_router.dart (null = مفيش Branch، زي الـ AR)
  final int? branch;
}

/// Bottom Navigation بشكل Figma:
/// التاب المختار = دايرة خضرا فيها الأيقونة بيضا، وباقي التابات رمادي.
class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  /// خليها true لما شاشة الـ AR تبقى جاهزة. لحد وقتها بيظهر "AR قريباً".
  static const bool _arEnabled = false;

  // ترتيب branch لازم يطابق app_router.dart:
  // 0 = Home, 1 = Favorites, 2 = Cart, 3 = Profile
  static const _items = [
    _NavItem(Icons.home_outlined, 'Home', 0),
    _NavItem(Icons.favorite_border, 'Favorites', 1),
    _NavItem(Icons.view_in_ar_outlined, 'AR', null),
    _NavItem(Icons.shopping_cart_outlined, 'Cart', 2),
    _NavItem(Icons.person_outline, 'Profile', 3),
  ];

  void _onTap(BuildContext context, _NavItem item) {
    if (item.branch == null) {
      if (_arEnabled) {
        context.push(AppRoutes.arPath('1')); // TODO: اختيار المنتج الحقيقي
      } else {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(content: Text('AR coming soon')));
      }
      return;
    }
    navigationShell.goBranch(
      item.branch!,
      initialLocation: item.branch == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: c.surface,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 78.h,
            child: Row(
              children: [
                for (final item in _items)
                  Expanded(
                    child: _NavButton(
                      item: item,
                      selected: item.branch != null &&
                          item.branch == navigationShell.currentIndex,
                      onTap: () => _onTap(context, item),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final _NavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    const duration = Duration(milliseconds: 220);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          AnimatedPositioned(
            duration: duration,
            curve: Curves.easeOut,
            left: 0,
            right: 0,
            top: selected ? 2.h : 10.h,
            child: Center(
              child: AnimatedContainer(
                duration: duration,
                width: 52.r,
                height: 52.r,
                decoration: BoxDecoration(
                  color: selected ? c.primary : Colors.transparent,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  item.icon,
                  size: 26.sp,
                  color: selected
                      ? c.onPrimary
                      : c.textSecondary,
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 6.h,
            child: Text(
              item.label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                color: selected
                    ? c.textPrimary
                    : c.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}