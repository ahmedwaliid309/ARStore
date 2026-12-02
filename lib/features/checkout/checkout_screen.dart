import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:decora/core/router/app_router.dart';
import 'package:decora/core/theme/app_colors.dart';
import 'package:decora/core/widgets/state_views.dart';
import 'package:decora/features/cart/cart_screen.dart' show kDeliveryFee, egpPrice;
import 'package:decora/providers/cart_provider.dart';
import 'package:decora/providers/orders_provider.dart';

class _Address {
  const _Address({
    required this.name,
    required this.phone,
    required this.street,
    required this.city,
  });

  final String name;
  final String phone;
  final String street;
  final String city;
}

enum _Pay { card, cash, wallet }

String _payLabel(_Pay p) => switch (p) {
  _Pay.card => 'Credit card',
  _Pay.cash => 'Cash on delivery',
  _Pay.wallet => 'Mobile wallet',
};

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {

  _Address? _address;
  _Pay? _pay;
  final _payFormKey = GlobalKey<FormState>();
  bool _payValid = false;
  bool _placing = false;
  bool _placed = false;
  String? _orderId;

  Future<void> _editAddress() async {
    final result = await showModalBottomSheet<_Address>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _AddressSheet(initial: _address),
    );
    if (result != null && mounted) setState(() => _address = result);
  }

  Future<void> _placeOrder() async {
    if (_placing) return;
    final cart = context.read<CartProvider>();
    if (cart.isEmpty) return;

    if (_address == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add a delivery address')),
      );
      return;
    }

    if (_pay == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please choose a payment method')),
      );
      return;
    }

    if (_pay != _Pay.cash && !(_payFormKey.currentState?.validate() ?? false)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please complete your payment details')),
      );
      return;
    }

    _orderId ??= 'ORD-${DateTime.now().millisecondsSinceEpoch}';
    setState(() => _placing = true);

    try {
      final a = _address!;
      final order = await context
          .read<OrdersProvider>()
          .placeOrder(
        items: List.of(cart.items),
        total: cart.total + kDeliveryFee,
        address: {
          'name': a.name,
          'phone': a.phone,
          'street': a.street,
          'city': a.city,
        },
        paymentMethod: _payLabel(_pay!),
        orderId: _orderId,
      )
          .timeout(const Duration(seconds: 15));
      if (!mounted) return;
      setState(() => _placed = true);
      await Future.delayed(const Duration(milliseconds: 500));
      cart.clear();
      if (!mounted) return;
      context.go(AppRoutes.orderConfirmationPath(order.id));
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _placing = false;
        _placed = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Couldn't place your order. Please try again.")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _Header(onBack: () => context.pop()),
            Expanded(
              child: cart.isEmpty
                  ? EmptyView(
                icon: Icons.shopping_bag_outlined,
                title: 'Your cart is empty',
                actionLabel: 'Back to cart',
                onAction: () => context.go(AppRoutes.cart),
              )
                  : ListView(
                padding: EdgeInsets.fromLTRB(24.w, 8.h, 24.w, 16.h),
                children: [
                  _Stepper(
                    addressDone: _address != null,
                    paymentDone: _pay != null && _payValid,
                    placed: _placed,
                  ),
                  SizedBox(height: 16.h),
                  _AddressCard(address: _address, onEdit: _editAddress),
                  SizedBox(height: 14.h),
                  _PaymentCard(
                    selected: _pay,
                    formKey: _payFormKey,
                    onChanged: (v) => setState(() {
                      _pay = v;
                      _payValid = v == _Pay.cash;
                    }),
                    onValidChanged: (ok) {
                      if (ok != _payValid) setState(() => _payValid = ok);
                    },
                  ),
                  SizedBox(height: 14.h),
                  const _OrderSummary(),
                ],
              ),
            ),
            if (!cart.isEmpty)
              Padding(
                padding: EdgeInsets.fromLTRB(24.w, 0, 24.w, 16.h),
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    minimumSize: Size(double.infinity, 54.h),
                  ),
                  onPressed: _placing ? null : _placeOrder,
                  child: _placing
                      ? SizedBox(
                    width: 22.w,
                    height: 22.w,
                    child: const CircularProgressIndicator(strokeWidth: 2),
                  )
                      : Text('Place Order · ${egpPrice(cart.total + kDeliveryFee)}'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────── Header + Stepper ─────────────────────────
class _Header extends StatelessWidget {
  const _Header({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(24.w, 12.h, 24.w, 8.h),
      child: Row(
        children: [
          InkWell(
            onTap: onBack,
            customBorder: const CircleBorder(),
            child: Container(
              width: 44.w,
              height: 44.w,
              decoration: const BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.chevron_left, color: AppColors.primary, size: 26.sp),
            ),
          ),
          Expanded(
            child: Text(
              'Checkout',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 24.sp,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
          SizedBox(width: 44.w),
        ],
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.addressDone,
    required this.paymentDone,
    required this.placed,
  });

  final bool addressDone;
  final bool paymentDone;
  final bool placed;

  @override
  Widget build(BuildContext context) {
    final ready = addressDone && paymentDone;

    Widget dot(String label, int n, {required bool done, required bool active}) {
      final filled = done || active;
      return Column(
        children: [
          Container(
            width: 40.w,
            height: 40.w,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: filled ? AppColors.primary : AppColors.surface,
              shape: BoxShape.circle,
            ),
            child: done
                ? Icon(Icons.check, color: AppColors.onPrimary, size: 22.sp)
                : Text(
              '$n',
              style: TextStyle(
                fontSize: 16.sp,
                fontWeight: FontWeight.w600,
                color: filled ? AppColors.onPrimary : AppColors.textPrimary,
              ),
            ),
          ),
          SizedBox(height: 6.h),
          Text(
            label,
            style: TextStyle(
              fontSize: 13.sp,
              color: filled ? AppColors.primary : AppColors.textSecondary,
            ),
          ),
        ],
      );
    }

    Widget line(bool on) => Expanded(
      child: Padding(
        padding: EdgeInsets.only(bottom: 22.h),
        child: Container(
          height: 2,
          color: on ? AppColors.primary : AppColors.border,
        ),
      ),
    );

    return Row(
      children: [
        dot('Address', 1, done: addressDone, active: !addressDone),
        line(addressDone),
        dot('Payment', 2,
            done: paymentDone, active: addressDone && !paymentDone),
        line(paymentDone),
        dot('Done', 3, done: placed, active: ready && !placed),
      ],
    );
  }
}

// ───────────────────────── كروت الشاشة ─────────────────────────
class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: EdgeInsets.all(16.r),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(20.r),
    ),
    child: child,
  );
}

class _IconBadge extends StatelessWidget {
  const _IconBadge(this.icon);

  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    width: 44.w,
    height: 44.w,
    decoration: const BoxDecoration(
      color: AppColors.chip,
      shape: BoxShape.circle,
    ),
    child: Icon(icon, color: AppColors.primary, size: 22.sp),
  );
}

class _AddressCard extends StatelessWidget {
  const _AddressCard({required this.address, required this.onEdit});

  final _Address? address;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final a = address;

    return _Card(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _IconBadge(Icons.location_on_outlined),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Delivery address',
                    style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w600)),
                SizedBox(height: 4.h),
                Text(
                  a == null
                      ? 'Add where you want your order delivered'
                      : '${a.name}\n${a.street}\n${a.city} · ${a.phone}',
                  style: TextStyle(
                    fontSize: 13.sp,
                    height: 1.4,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: onEdit,
            child: Text(a == null ? 'Add' : 'Edit',
                style: TextStyle(fontSize: 13.sp, color: AppColors.primary)),
          ),
        ],
      ),
    );
  }
}

class _PaymentCard extends StatelessWidget {
  const _PaymentCard({
    required this.selected,
    required this.onChanged,
    required this.formKey,
    required this.onValidChanged,
  });

  final _Pay? selected;
  final ValueChanged<_Pay> onChanged;
  final GlobalKey<FormState> formKey;
  final ValueChanged<bool> onValidChanged;

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const _IconBadge(Icons.credit_card_outlined),
              SizedBox(width: 12.w),
              Text('Payment method',
                  style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w600)),
            ],
          ),
          SizedBox(height: 14.h),
          _PayOption(
            icon: Icons.credit_card,
            title: 'Credit card',
            subtitle: 'Visa, Mastercard',
            selected: selected == _Pay.card,
            onTap: () => onChanged(_Pay.card),
          ),
          SizedBox(height: 10.h),
          _PayOption(
            icon: Icons.payments_outlined,
            title: 'Cash on delivery',
            subtitle: 'Pay when you receive your order',
            selected: selected == _Pay.cash,
            onTap: () => onChanged(_Pay.cash),
          ),
          SizedBox(height: 10.h),
          _PayOption(
            icon: Icons.account_balance_wallet_outlined,
            title: 'Mobile wallet',
            subtitle: 'Vodafone Cash, Orange Cash',
            selected: selected == _Pay.wallet,
            onTap: () => onChanged(_Pay.wallet),
          ),
          if (selected == _Pay.card || selected == _Pay.wallet) ...[
            SizedBox(height: 16.h),
            _PayDetails(
              kind: selected!,
              formKey: formKey,
              onValidChanged: onValidChanged,
            ),
          ],
        ],
      ),
    );
  }
}

class _PayOption extends StatelessWidget {
  const _PayOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14.r),
      child: Container(
        padding: EdgeInsets.all(10.r),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 52.w,
              height: 40.h,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(10.r),
              ),
              child: Icon(icon, size: 22.sp, color: AppColors.primary),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w600)),
                  Text(subtitle,
                      style: TextStyle(
                          fontSize: 12.sp, color: AppColors.textSecondary)),
                ],
              ),
            ),
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: selected ? AppColors.primary : AppColors.textSecondary,
              size: 22.sp,
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderSummary extends StatelessWidget {
  const _OrderSummary();

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();

    Widget row(String l, String v, {bool bold = false}) =>
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(l,
                style: TextStyle(
                  fontSize: bold ? 16.sp : 13.sp,
                  fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
                  color: bold ? AppColors.textPrimary : AppColors.textSecondary,
                )),
            Text(v,
                style: TextStyle(
                  fontSize: bold ? 18.sp : 14.sp,
                  fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
                  color: bold ? AppColors.primary : AppColors.textPrimary,
                )),
          ],
        );

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const _IconBadge(Icons.inventory_2_outlined),
              SizedBox(width: 12.w),
              Text('Order summary',
                  style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w600)),
            ],
          ),
          SizedBox(height: 14.h),
          for (final item in cart.items)
            Padding(
              padding: EdgeInsets.only(bottom: 10.h),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.product.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 14.sp, fontWeight: FontWeight.w500)),
                        Text('Q ${item.quantity}',
                            style: TextStyle(
                                fontSize: 12.sp, color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                  Text(egpPrice(item.subtotal),
                      style: TextStyle(fontSize: 13.sp, color: AppColors.primary)),
                ],
              ),
            ),
          SizedBox(height: 4.h),
          row('Subtotal', egpPrice(cart.total)),
          SizedBox(height: 6.h),
          row('Delivery', egpPrice(kDeliveryFee)),
          Padding(
            padding: EdgeInsets.symmetric(vertical: 10.h),
            child: const Divider(height: 1, color: AppColors.border),
          ),
          row('Total', egpPrice(cart.total + kDeliveryFee), bold: true),
        ],
      ),
    );
  }
}

// ───────────────────────── فورم العنوان ─────────────────────────
class _AddressSheet extends StatefulWidget {
  const _AddressSheet({required this.initial});

  final _Address? initial;

  @override
  State<_AddressSheet> createState() => _AddressSheetState();
}

class _AddressSheetState extends State<_AddressSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial?.name);
  late final _phone = TextEditingController(text: widget.initial?.phone);
  late final _street = TextEditingController(text: widget.initial?.street);
  late final _city = TextEditingController(text: widget.initial?.city);

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _street.dispose();
    _city.dispose();
    super.dispose();
  }

  String? _required(String? v, String what) =>
      (v == null || v.trim().isEmpty) ? 'Please enter $what' : null;

  String? _phoneCheck(String? v) {
    final digits = (v ?? '').trim();
    if (digits.isEmpty) return 'Please enter your phone number';
    if (!RegExp(r'^\d{11}$').hasMatch(digits)) {
      return 'Phone number must be exactly 11 digits';
    }
    return null;
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      _Address(
        name: _name.text.trim(),
        phone: _phone.text.trim(),
        street: _street.text.trim(),
        city: _city.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        24.w,
        0,
        24.w,
        MediaQuery.of(context).viewInsets.bottom + 24.h,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Delivery address',
                  style: TextStyle(fontSize: 20.sp, fontWeight: FontWeight.w700)),
              SizedBox(height: 16.h),
              TextFormField(
                controller: _name,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Full name'),
                validator: (v) => _required(v, 'your name'),
              ),
              SizedBox(height: 12.h),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(11),
                ],
                decoration: const InputDecoration(labelText: 'Phone'),
                validator: _phoneCheck,
              ),
              SizedBox(height: 12.h),
              TextFormField(
                controller: _street,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Street address'),
                validator: (v) => _required(v, 'your address'),
              ),
              SizedBox(height: 12.h),
              TextFormField(
                controller: _city,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(labelText: 'City'),
                validator: (v) => _required(v, 'your city'),
                onFieldSubmitted: (_) => _save(),
              ),
              SizedBox(height: 20.h),
              ElevatedButton(onPressed: _save, child: const Text('Save address')),
            ],
          ),
        ),
      ),
    );
  }
}

// ───────────────────────── تفاصيل الدفع ─────────────────────────
// UI only: nothing here is stored or sent anywhere.
class _PayDetails extends StatefulWidget {
  const _PayDetails({
    required this.kind,
    required this.formKey,
    required this.onValidChanged,
  });

  final _Pay kind;
  final GlobalKey<FormState> formKey;
  final ValueChanged<bool> onValidChanged;

  @override
  State<_PayDetails> createState() => _PayDetailsState();
}

class _PayDetailsState extends State<_PayDetails> {
  final _holder = TextEditingController();
  final _number = TextEditingController();
  final _expiry = TextEditingController();
  final _cvv = TextEditingController();
  final _wallet = TextEditingController();

  @override
  void dispose() {
    _holder.dispose();
    _number.dispose();
    _expiry.dispose();
    _cvv.dispose();
    _wallet.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant _PayDetails old) {
    super.didUpdateWidget(old);
    if (old.kind != widget.kind) {
      _holder.clear();
      _number.clear();
      _expiry.clear();
      _cvv.clear();
      _wallet.clear();
    }
  }

  String? _holderCheck(String? v) =>
      (v == null || v.trim().length < 3) ? 'Please enter the name on the card' : null;

  String? _numberCheck(String? v) {
    final d = (v ?? '').replaceAll(' ', '');
    if (d.isEmpty) return 'Please enter your card number';
    if (d.length != 16) return 'Card number must be 16 digits';
    return null;
  }

  String? _expiryCheck(String? v) {
    final s = (v ?? '').trim();
    if (!RegExp(r'^\d{2}/\d{2}$').hasMatch(s)) return 'Use MM/YY';
    final month = int.parse(s.substring(0, 2));
    final year = 2000 + int.parse(s.substring(3));
    if (month < 1 || month > 12) return 'Invalid month';
    final now = DateTime.now();
    if (year < now.year || (year == now.year && month < now.month)) {
      return 'Card has expired';
    }
    return null;
  }

  String? _cvvCheck(String? v) =>
      RegExp(r'^\d{3}$').hasMatch((v ?? '').trim()) ? null : 'CVV must be 3 digits';

  String? _walletCheck(String? v) {
    final d = (v ?? '').trim();
    if (d.isEmpty) return 'Please enter your wallet number';
    if (!RegExp(r'^01\d{9}$').hasMatch(d)) {
      return 'Enter 11 digits starting with 01';
    }
    return null;
  }

  void _changed() {
    final ok = widget.kind == _Pay.card
        ? _holderCheck(_holder.text) == null &&
        _numberCheck(_number.text) == null &&
        _expiryCheck(_expiry.text) == null &&
        _cvvCheck(_cvv.text) == null
        : _walletCheck(_wallet.text) == null;
    widget.onValidChanged(ok);
  }

  @override
  Widget build(BuildContext context) {
    final isCard = widget.kind == _Pay.card;
    return Form(
      key: widget.formKey,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: isCard
          ? Column(
        children: [
          TextFormField(
            controller: _holder,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(labelText: 'Name on card'),
            validator: _holderCheck,
            onChanged: (_) => _changed(),
          ),
          SizedBox(height: 12.h),
          TextFormField(
            controller: _number,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            inputFormatters: [_CardNumberFormatter()],
            decoration: const InputDecoration(
              labelText: 'Card number',
              hintText: '1234 5678 9012 3456',
              suffixIcon: Icon(Icons.credit_card),
            ),
            validator: _numberCheck,
            onChanged: (_) => _changed(),
          ),
          SizedBox(height: 12.h),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _expiry,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [_ExpiryFormatter()],
                  decoration: const InputDecoration(
                    labelText: 'Expiry',
                    hintText: 'MM/YY',
                  ),
                  validator: _expiryCheck,
                  onChanged: (_) => _changed(),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: TextFormField(
                  controller: _cvv,
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  textInputAction: TextInputAction.done,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(3),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'CVV',
                    hintText: '123',
                  ),
                  validator: _cvvCheck,
                  onChanged: (_) => _changed(),
                ),
              ),
            ],
          ),
          SizedBox(height: 10.h),
          Row(
            children: [
              Icon(Icons.lock_outline,
                  size: 14.sp, color: AppColors.textSecondary),
              SizedBox(width: 6.w),
              Text(
                'Your card details are encrypted and secure',
                style: TextStyle(
                    fontSize: 12.sp, color: AppColors.textSecondary),
              ),
            ],
          ),
        ],
      )
          : TextFormField(
        controller: _wallet,
        keyboardType: TextInputType.phone,
        textInputAction: TextInputAction.done,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(11),
        ],
        decoration: const InputDecoration(
          labelText: 'Wallet number',
          hintText: '01XXXXXXXXX',
          prefixIcon: Icon(Icons.phone_android_outlined),
        ),
        validator: _walletCheck,
        onChanged: (_) => _changed(),
      ),
    );
  }
}

class _CardNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    var d = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (d.length > 16) d = d.substring(0, 16);
    final b = StringBuffer();
    for (var i = 0; i < d.length; i++) {
      if (i > 0 && i % 4 == 0) b.write(' ');
      b.write(d[i]);
    }
    final t = b.toString();
    return TextEditingValue(
      text: t,
      selection: TextSelection.collapsed(offset: t.length),
    );
  }
}

class _ExpiryFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    var d = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (d.length > 4) d = d.substring(0, 4);
    final t = d.length >= 3 ? '${d.substring(0, 2)}/${d.substring(2)}' : d;
    return TextEditingValue(
      text: t,
      selection: TextSelection.collapsed(offset: t.length),
    );
  }
}