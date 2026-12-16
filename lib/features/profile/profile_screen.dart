import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:decora/core/router/app_router.dart';
import 'package:decora/core/theme/app_colors.dart';
import 'package:decora/core/widgets/state_views.dart';
import 'package:decora/providers/auth_provider.dart';
import 'package:decora/providers/favorites_provider.dart';
import 'package:decora/providers/orders_provider.dart';

/// شاشة Profile. الاسم والإيميل من AuthProvider، والأعداد من Providers الموجودة.
/// الأجزاء اللي لسه مفيش لها Route أو مصدر بيانات (UI بس) بتعرض "Coming soon".
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  // ───────── Actions ─────────

  void _comingSoon(BuildContext context) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Coming soon')));
  }

  /// الرجوع: لو مفيش شاشة قبلها نروح Home (لأن Profile تاب أساسي).
  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.home);
    }
  }

  /// Here we sign out then go to the Auth screen.
  void _logout(BuildContext context) {
    context.read<AuthProvider>().signOut();
    context.go(AppRoutes.auth);
  }

  /// الحروف الأولى من الاسم (AW). لو الاسم كلمة واحدة بنعرض حرف واحد.
  String _initials(String name) {
    final parts =
    name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts[1][0]).toUpperCase();
  }

  // ───────── Build ─────────

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    // حالة: مش مسجّل دخول.
    if (!auth.isLoggedIn) {
      return Scaffold(
        body: SafeArea(
          child: EmptyView(
            icon: Icons.person_outline,
            title: 'You are not logged in',
            subtitle: 'Login to see your profile',
            actionLabel: 'Login',
            onAction: () => context.go(AppRoutes.auth),
          ),
        ),
      );
    }

    final ordersCount = context.watch<OrdersProvider>().orders.length;
    final savedCount = context.watch<FavoritesProvider>().items.length;
    final c = AppColors.of(context);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(24.w, 24.h, 24.w, 24.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(context, auth, c),
              SizedBox(height: 20.h),
              _buildStats(ordersCount, savedCount, c),
              SizedBox(height: 16.h),
              _buildMenu(context, c),
              SizedBox(height: 16.h),
              _buildLogout(context, c),
            ],
          ),
        ),
      ),
    );
  }

  // ───────── Sections ─────────

  /// الشريط العلوي + الأفاتار + الاسم والإيميل.
  Widget _buildHeader(BuildContext context, AuthProvider auth, AppPalette c) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _circleButton(Icons.chevron_left, () => _back(context), c),
            Text(
              'Profile',
              style: TextStyle(
                fontSize: 24.sp,
                height: 29 / 24,
                fontWeight: FontWeight.w600,
                color: c.primaryText,
              ),
            ),
            // UI بس: Edit Profile مش مطلوب دلوقتي.
            _circleButton(Icons.edit_outlined, () => _comingSoon(context), c),
          ],
        ),
        SizedBox(height: 6.h),
        Container(
          width: 84.r,
          height: 84.r,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: c.primary,
            shape: BoxShape.circle,
          ),
          child: Text(
            _initials(auth.userName),
            style: TextStyle(
              fontSize: 30.sp,
              fontWeight: FontWeight.w700,
              color: c.onPrimary,
            ),
          ),
        ),
        SizedBox(height: 6.h),
        Text(
          auth.userName,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 24.sp,
            height: 29 / 24,
            fontWeight: FontWeight.w600,
            color: c.primaryText,
          ),
        ),
        SizedBox(height: 4.h),
        Text(
          auth.email,
          style: TextStyle(
            fontSize: 14.sp,
            height: 17 / 14,
            fontWeight: FontWeight.w500,
            color: c.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _circleButton(IconData icon, VoidCallback onTap, AppPalette c) {
    return Material(
      color: c.surface,
      shape: CircleBorder(
        side: BorderSide(color: c.border, width: 0.5),
      ),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 46.r,
          height: 46.r,
          child: Icon(icon, size: 23.sp, color: c.primaryText),
        ),
      ),
    );
  }

  /// كارت الإحصائيات (Orders / Saved / AR shots).
  Widget _buildStats(int orders, int saved, AppPalette c) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 30.w, vertical: 16.h),
      decoration: _cardDecoration(c),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _stat('$orders', 'Orders', c),
          _statDivider(c),
          _stat('$saved', 'Saved', c),
          _statDivider(c),
          // TODO(اللوجيك): AR shots مفيش لها مصدر بيانات لسه، قيمة مؤقتة.
          _stat('0', 'AR shots', c),
        ],
      ),
    );
  }

  Widget _stat(String value, String label, AppPalette c) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 24.sp,
            height: 29 / 24,
            fontWeight: FontWeight.w600,
            color: c.primaryText,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12.sp,
            height: 15 / 12,
            color: c.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _statDivider(AppPalette c) =>
      Container(width: 1, height: 44.h, color: c.border);

  /// كارت القايمة (My orders / My AR shots / Settings / Help & support).
  Widget _buildMenu(BuildContext context, AppPalette c) {
    final rows = <Widget>[
      _menuRow(
        icon: Icons.inventory_2_outlined,
        label: 'My orders',
        onTap: () => context.push(AppRoutes.orders),
        c: c,
      ),
      _menuRow(
        icon: Icons.photo_camera_outlined,
        label: 'My AR shots',
        onTap: () => context.push(AppRoutes.arShots),
        c: c,
      ),
      _menuRow(
        icon: Icons.settings_outlined,
        label: 'Settings',
        onTap: () => context.push(AppRoutes.settings),
        c: c,
      ),
      _menuRow(
        icon: Icons.help_outline,
        label: 'Help & support',
        onTap: () => _comingSoon(context),
        c: c,
      ),
    ];

    return Container(
      padding: EdgeInsets.all(16.r),
      decoration: _cardDecoration(c),
      child: Column(
        children: [
          for (int i = 0; i < rows.length; i++) ...[
            rows[i],
            if (i < rows.length - 1) ...[
              SizedBox(height: 10.h),
              Container(height: 1, color: c.border),
              SizedBox(height: 10.h),
            ],
          ],
        ],
      ),
    );
  }

  Widget _menuRow({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required AppPalette c,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12.r),
      child: SizedBox(
        height: 40.h,
        child: Row(
          children: [
            _iconCircle(icon, c.primaryText),
            SizedBox(width: 16.w),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 16.sp,
                  height: 19 / 16,
                  fontWeight: FontWeight.w500,
                  color: c.textPrimary,
                ),
              ),
            ),
            Icon(Icons.chevron_right, size: 24.sp, color: c.primaryText),
          ],
        ),
      ),
    );
  }

  /// دايرة الأيقونة (40×40) بلون فاتح من نفس لون الأيقونة.
  Widget _iconCircle(IconData icon, Color color) {
    return Container(
      width: 40.r,
      height: 40.r,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: 23.sp, color: color),
    );
  }

  /// كارت تسجيل الخروج.
  Widget _buildLogout(BuildContext context, AppPalette c) {
    return InkWell(
      onTap: () => _logout(context),
      borderRadius: BorderRadius.circular(20.r),
      child: Container(
        height: 62.h,
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: c.surface,
          border: Border.all(color: c.border),
          borderRadius: BorderRadius.circular(20.r),
        ),
        child: Row(
          children: [
            _iconCircle(Icons.logout, c.error),
            SizedBox(width: 16.w),
            Text(
              'Log out',
              style: TextStyle(
                fontSize: 16.sp,
                height: 19 / 16,
                fontWeight: FontWeight.w500,
                color: c.error,
              ),
            ),
          ],
        ),
      ),
    );
  }

  BoxDecoration _cardDecoration(AppPalette c) => BoxDecoration(
    color: c.surface,
    border: Border.all(color: c.border, width: 0.5),
    borderRadius: BorderRadius.circular(20.r),
  );
}
