import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';

import 'package:decora/core/theme/app_colors.dart';

import 'ar_overlay.dart';
import 'ar_shots_store.dart';

class RoomPhotoView extends StatefulWidget {
  final String modelPath;
  final String productName;
  final String? productId;

  /// أبعاد الأثاث الحقيقية بالسنتي (عند الزوم الافتراضي)
  final double widthCm;
  final double heightCm;

  /// بيتنادى لما المستخدم يدوس زرار الكارت. اربطه بالـ Cart بتاعكم.
  final VoidCallback? onAddToCart;

  const RoomPhotoView({
    super.key,
    required this.modelPath,
    this.productName = 'Room Preview',
    this.productId,
    this.widthCm = 210,
    this.heightCm = 85,
    this.onAddToCart,
  });

  @override
  State<RoomPhotoView> createState() => _RoomPhotoViewState();
}

class _RoomPhotoViewState extends State<RoomPhotoView> {
  static const double _modelSize = 380;
  static const double _handleSize = 42;

  final ImagePicker _picker = ImagePicker();
  File? _roomImage;

  Offset? _pos; // مركز صندوق الموديل (مكان المقبض)
  Size _area = Size.zero;

  bool _locked = false;
  bool _saving = false;
  bool _flash = false;
  ArUnit? _unit;

  dynamic _web; // WebViewController بتاع model_viewer_plus
  Timer? _poll;

  // المقبض بيظهر وقت اللمس/التحريك ويختفي بعد لحظات من ترك الإصبع
  bool _showHandle = false;
  Timer? _hideTimer;
  int _touches = 0;

  void _touchDown() {
    _touches++;
    _hideTimer?.cancel();
    if (!_showHandle) setState(() => _showHandle = true);
  }

  void _touchUp() {
    _touches = (_touches - 1).clamp(0, 10);
    if (_touches > 0) return;
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => _showHandle = false);
    });
  }
  double? _initialRadius; // مسافة الكاميرا الأولية (أساس حساب المقاس)
  double? _radius; // مسافة الكاميرا الحالية (الزوم)

  @override
  void initState() {
    super.initState();
    ArShotsStore.instance.load();
  }

  @override
  void dispose() {
    _poll?.cancel();
    _hideTimer?.cancel();
    super.dispose();
  }

  // ───────────── اختيار الصورة ─────────────
  Future<void> _pickRoomImage(ImageSource source) async {
    try {
      final image = await _picker.pickImage(source: source, imageQuality: 90);
      if (image == null || !mounted) return;
      setState(() {
        _roomImage = File(image.path);
        _pos = null; // يتظبط على أول layout
        _locked = false;
        _initialRadius = null;
        _radius = null;
      });
    } catch (_) {
      _toast('Could not open camera or gallery');
    }
  }

  void _showImageOptions() {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Take Photo'),
              onTap: () {
                Navigator.pop(context);
                _pickRoomImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Choose from Gallery'),
              onTap: () {
                Navigator.pop(context);
                _pickRoomImage(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  // ───────────── الـ model-viewer (JS) ─────────────
  void _onWebViewCreated(dynamic controller) {
    _web = controller;
    _poll?.cancel();
    _initialRadius = null;
    // بنقرا مسافة الكاميرا كل شوية: أول قراءة صالحة = الزوم الأساسي
    // وبعد كده النسبة بينهم هي نسبة التكبير (تأثيرها على المقاس المعروض)
    _poll = Timer.periodic(const Duration(milliseconds: 700), (_) async {
      if (_web == null || _saving || !mounted) return;
      try {
        final r = await _web.runJavaScriptReturningResult(
            "(function(){var m=document.querySelector('model-viewer');"
                "return m ? m.getCameraOrbit().radius : 0;})()");
        final v = double.tryParse(r.toString().replaceAll('"', ''));
        if (v == null || v <= 0 || v.isNaN) return;
        _initialRadius ??= v;
        if (_radius != v && mounted) setState(() => _radius = v);
      } catch (_) {}
    });
  }

  /// تدوير 45° حوالين الموديل بدون إعادة تحميل
  Future<void> _rotate() async {
    if (_locked || _web == null) return;
    try {
      await _web.runJavaScript(
          "(function(){var m=document.querySelector('model-viewer');"
              "var o=m.getCameraOrbit();"
              "m.cameraOrbit=(o.theta+Math.PI/4)+'rad '+o.phi+'rad '+o.radius+'m';})()");
    } catch (_) {}
  }

  // ───────────── لقطة الشاشة ─────────────
  /// الـ WebView مبيتصورش بالـ RepaintBoundary، فبنطلع صورة الموديل من
  /// الـ model-viewer نفسه ونركّبها على صورة الأوضة بنفس المكان والحجم.
  Future<Uint8List?> _modelPng() async {
    final c = _web;
    if (c == null) return null;
    final r = await c.runJavaScriptReturningResult(
        "document.querySelector('model-viewer').toDataURL('image/png')");
    final s = r.toString().replaceAll('"', '').replaceAll(r'\/', '/');
    final i = s.indexOf('base64,');
    if (i < 0) return null;
    return base64Decode(s.substring(i + 7));
  }

  Future<Uint8List> _composite(Uint8List modelPng) async {
    final room = await decodeImageFromList(await _roomImage!.readAsBytes());
    final model = await decodeImageFromList(modelPng);

    final roomSize = Size(room.width.toDouble(), room.height.toDouble());
    final fit = applyBoxFit(BoxFit.contain, roomSize, _area);
    final shown =
    Alignment.center.inscribe(fit.destination, Offset.zero & _area);
    final k = roomSize.width / shown.width;

    final p = _pos! - const Offset(_modelSize / 2, _modelSize / 2);
    final dest = Rect.fromLTWH(
      (p.dx - shown.left) * k,
      (p.dy - shown.top) * k,
      _modelSize * k,
      _modelSize * k,
    );

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawImage(room, Offset.zero, Paint());
    canvas.drawImageRect(
      model,
      Rect.fromLTWH(0, 0, model.width.toDouble(), model.height.toDouble()),
      dest,
      Paint()..filterQuality = FilterQuality.high,
    );
    final out = await recorder.endRecording().toImage(room.width, room.height);
    final data = await out.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  }

  Future<void> _takeShot() async {
    if (_saving || _roomImage == null || _pos == null) return;
    setState(() => _saving = true);
    try {
      final modelPng = await _modelPng();
      if (modelPng == null) throw Exception('no model image');
      final bytes = await _composite(modelPng);

      await ArShotsStore.instance.save(
        bytes,
        productId: widget.productId,
        productName: widget.productName,
      );

      if (!mounted) return;
      setState(() => _flash = true);
      Future.delayed(const Duration(milliseconds: 120), () {
        if (mounted) setState(() => _flash = false);
      });
      _toast('Saved to My AR Shots');
    } catch (_) {
      _toast('Could not take the picture');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _addToCart() {
    widget.onAddToCart?.call();
    _toast('${widget.productName} added to cart');
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(msg),
        duration: const Duration(seconds: 2),
      ));
  }

  /// المقاس المعروض = المقاس الأصلي × (الزوم الحالي / الزوم الأولي)
  String? get _sizeLabel {
    final r0 = _initialRadius;
    final r = _radius;
    if (r0 == null || r == null || r <= 0) return null;
    final k = r0 / r;
    final w = widget.widthCm * k;
    final h = widget.heightCm * k;
    if (_unit == ArUnit.inch) {
      return '${(w / 2.54).round()} × ${(h / 2.54).round()} in';
    }
    return '${w.round()} × ${h.round()} cm';
  }

  // ───────────── UI ─────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: _roomImage == null ? _emptyState() : _editor(),
    );
  }

  Widget _emptyState() {
    return Container(
      color: AppColors.background,
      child: SafeArea(
        child: Stack(
          children: [
            Positioned(
              top: 12.h,
              left: 16.w,
              child: GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  width: 44.w,
                  height: 44.w,
                  decoration: BoxDecoration(
                      color: AppColors.surface, shape: BoxShape.circle),
                  child:
                  Icon(Icons.close, color: AppColors.primary, size: 22.w),
                ),
              ),
            ),
            Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 24.w),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add_photo_alternate_outlined,
                        size: 80.w, color: AppColors.primary),
                    SizedBox(height: 16.h),
                    const Text('Add a photo of your room'),
                    SizedBox(height: 24.h),
                    SizedBox(
                      width: double.infinity,
                      height: 52.h,
                      child: ElevatedButton.icon(
                        onPressed: () => _pickRoomImage(ImageSource.camera),
                        icon: const Icon(Icons.camera_alt),
                        label: const Text('Take Photo'),
                      ),
                    ),
                    SizedBox(height: 12.h),
                    SizedBox(
                      width: double.infinity,
                      height: 52.h,
                      child: OutlinedButton.icon(
                        onPressed: () => _pickRoomImage(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library),
                        label: const Text('Choose from Gallery'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _editor() {
    return LayoutBuilder(
      builder: (context, constraints) {
        _area = Size(constraints.maxWidth, constraints.maxHeight);

        // _pos = مركز الموديل = مكان المقبض. المقبض يقدر يروح أي مكان في الشاشة
        // (والموديل يتحرك معاه حتى لو جزء منه خرج بره).
        const half = _handleSize / 2;
        final minX = half;
        final maxX = _area.width - half;
        final minY = half;
        final maxY = _area.height - half;

        _pos ??= Offset(_area.width / 2, _area.height * 0.5);
        final center = Offset(
          _pos!.dx.clamp(minX, maxX),
          _pos!.dy.clamp(minY, maxY),
        );
        final pos = center - const Offset(_modelSize / 2, _modelSize / 2);

        return Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned.fill(
              child: Image.file(_roomImage!, fit: BoxFit.contain),
            ),

            // الموديل 3D (لف بصباع، تكبير/تصغير بصباعين) + مقبض التحريك
            Positioned(
              left: pos.dx,
              top: pos.dy,
              width: _modelSize,
              height: _modelSize,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  SizedBox(
                    width: _modelSize,
                    height: _modelSize,
                    // pause: بيقفل اللف والتكبير (من غير إعادة تحميل)
                    child: IgnorePointer(
                      ignoring: _locked,
                      child: ModelViewer(
                        src: widget.modelPath,
                        backgroundColor: Colors.transparent,
                        cameraControls: true,
                        autoRotate: false,
                        ar: false,
                        onWebViewCreated: _onWebViewCreated,
                      ),
                    ),
                  ),
                  // بيلتقط اللمس على الأثاث (من غير ما يمنع اللف/التكبير)
                  Positioned.fill(
                    child: Listener(
                      behavior: HitTestBehavior.translucent,
                      onPointerDown: (_) => _touchDown(),
                      onPointerUp: (_) => _touchUp(),
                      onPointerCancel: (_) => _touchUp(),
                    ),
                  ),
                  // المقبض فوق الأثاث نفسه (في منتصف الموديل)
                  Positioned(
                    left: (_modelSize - _handleSize) / 2,
                    top: (_modelSize - _handleSize) / 2,
                    child: GestureDetector(
                      onPanDown: (_) => _touchDown(),
                      onPanEnd: (_) => _touchUp(),
                      onPanCancel: _touchUp,
                      onPanUpdate: _locked
                          ? null
                          : (d) {
                        setState(() {
                          _pos = Offset(
                            (center.dx + d.delta.dx).clamp(minX, maxX),
                            (center.dy + d.delta.dy).clamp(minY, maxY),
                          );
                        });
                      },
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 250),
                        opacity: !_showHandle ? 0 : (_locked ? 0.4 : 1),
                        child: Container(
                          width: _handleSize,
                          height: _handleSize,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border:
                            Border.all(color: Colors.black54, width: 1.5),
                            boxShadow: const [
                              BoxShadow(
                                color: Colors.black26,
                                blurRadius: 5,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          child: const Icon(Icons.open_with,
                              size: 24, color: Colors.black87),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            if (_flash)
              Positioned.fill(
                child: IgnorePointer(child: Container(color: Colors.white)),
              ),

            Positioned.fill(
              child: ArOverlay(
                productName: widget.productName,
                hint: _locked
                    ? 'Model is locked'
                    : 'Use the handle to move · Pinch to zoom',
                locked: _locked,
                unit: _unit,
                sizeLabel: _sizeLabel,
                onClose: () => Navigator.of(context).pop(),
                onRotate: _rotate,
                onUnitChanged: (u) => setState(() => _unit = u),
                onToggleLock: () => setState(() => _locked = !_locked),
                onCapture: _takeShot,
                onAddToCart: _addToCart,
                topRight: GestureDetector(
                  onTap: _showImageOptions,
                  child: Container(
                    width: 44.w,
                    height: 44.w,
                    decoration: BoxDecoration(
                        color: AppColors.surface, shape: BoxShape.circle),
                    child: Icon(Icons.image_outlined,
                        color: AppColors.primary, size: 22.w),
                  ),
                ),
              ),
            ),

            if (_saving)
              const Positioned.fill(
                child: IgnorePointer(
                  child: Center(child: CircularProgressIndicator()),
                ),
              ),
          ],
        );
      },
    );
  }
}