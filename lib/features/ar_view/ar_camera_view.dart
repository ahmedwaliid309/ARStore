import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_reality/datatypes/config_planedetection.dart';
import 'package:flutter_reality/datatypes/hittest_result_types.dart';
import 'package:flutter_reality/datatypes/node_types.dart';
import 'package:flutter_reality/managers/ar_anchor_manager.dart';
import 'package:flutter_reality/managers/ar_location_manager.dart';
import 'package:flutter_reality/managers/ar_object_manager.dart';
import 'package:flutter_reality/managers/ar_session_manager.dart';
import 'package:flutter_reality/models/ar_hittest_result.dart';
import 'package:flutter_reality/models/ar_node.dart';
import 'package:flutter_reality/widgets/ar_view.dart';
import 'package:vector_math/vector_math_64.dart' as vector;

import 'package:decora/core/theme/app_colors.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'ar_overlay.dart';
import 'ar_shots_store.dart';
import 'room_photo_view.dart';

class ArCameraView extends StatefulWidget {
  final String modelPath;
  final String productName;
  final String? productId;

  /// أبعاد الأثاث الحقيقية بالسنتي (عند الحجم الافتراضي)
  final double widthCm;
  final double heightCm;

  /// بيتنادى لما المستخدم يدوس زرار الكارت. اربطه بالـ Cart بتاعكم.
  final VoidCallback? onAddToCart;

  const ArCameraView({
    super.key,
    required this.modelPath,
    this.productName = 'AR Preview',
    this.productId,
    this.widthCm = 210,
    this.heightCm = 85,
    this.onAddToCart,
  });

  @override
  State<ArCameraView> createState() => _ArCameraViewState();
}

class _ArCameraViewState extends State<ArCameraView> {
  static const double _initialScale = 0.5;
  static const double _minScale = 0.2;
  static const double _maxScale = 1.5;

  ARSessionManager? _sessionManager;
  ARObjectManager? _objectManager;

  /// الـ node المعروض حاليًا (علشان نقدر نشيله ونحط بداله)
  ARNode? _node;

  bool _placed = false;
  bool _locked = false;
  bool _busy = false;
  bool _dirty = false;
  bool _flash = false;
  String? _sessionError;

  vector.Vector3? _position;
  double _scale = _initialScale;
  double _rotationDeg = 0;
  ArUnit? _unit;

  final Map<int, Offset> _pointers = {};
  double? _pinchStartDist;
  double _pinchStartScale = _initialScale;
  Timer? _throttle;

  bool get _isNetwork => widget.modelPath.startsWith('http');

  @override
  void initState() {
    super.initState();
    ArShotsStore.instance.load();
  }

  // ───────────── AR ─────────────
  Future<void> _onArViewCreated(
      ARSessionManager sessionManager,
      ARObjectManager objectManager,
      ARAnchorManager anchorManager,
      ARLocationManager locationManager,
      ) async {
    _sessionManager = sessionManager;
    _objectManager = objectManager;
    sessionManager.onError = _onSessionError;

    try {
      await sessionManager.onInitialize(
        showFeaturePoints: false,
        showPlanes: true,
        showWorldOrigin: false,
        handleTaps: true,
        // الـ pinch والتحريك بنتعامل معاهم بنفسنا
        handlePans: false,
        handleRotation: false,
      );
      await objectManager.onInitialize();

      sessionManager.onPlaneOrPointTap = _onPlaneTap;
    } catch (e) {
      _onSessionError(e.toString());
    }
  }

  void _onSessionError(String message) {
    if (!mounted) return;
    final clean = message.trim();
    final hasUsefulDetails =
        clean.isNotEmpty && !clean.endsWith(': null') && clean != 'null';
    setState(() {
      _sessionError = hasUsefulDetails
          ? clean
          : 'Could not start an ARCore session on this device or emulator. '
              'You can preview this item on a photo of your room instead.';
    });
  }

  void _openRoomPhotoFallback() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => RoomPhotoView(
          modelPath: widget.modelPath,
          productId: widget.productId,
          productName: widget.productName,
          widthCm: widget.widthCm,
          heightCm: widget.heightCm,
          onAddToCart: widget.onAddToCart,
        ),
      ),
    );
  }

  void _onPlaneTap(List<ARHitTestResult> hits) {
    if (_locked) return;

    // زي الأول: بنتعامل مع الـ planes بس
    ARHitTestResult? hit;
    for (final h in hits) {
      if (h.type == ARHitTestResultType.plane) {
        hit = h;
        break;
      }
    }
    if (hit == null) return;

    _position = hit.worldTransform.getTranslation();
    _syncNode();
  }

  Future<void> _syncNode() async {
    final objects = _objectManager;
    final pos = _position;
    if (objects == null || pos == null) return;

    if (_busy) {
      _dirty = true;
      return;
    }
    _busy = true;
    try {
      final old = _node;
      if (old != null) {
        await objects.removeNode(old);
        _node = null;
      }

      final q = vector.Quaternion.axisAngle(
          vector.Vector3(0, 1, 0), _rotationDeg * math.pi / 180);

      final node = ARNode(
        type: _isNetwork ? NodeType.webGLB : NodeType.localGLTF2,
        uri: widget.modelPath,
        transformation: vector.Matrix4.compose(
          pos,
          q,
          vector.Vector3(_scale, _scale, _scale),
        ),
      );

      final ok = await objects.addNode(node);
      if (ok == true) {
        _node = node;
        if (mounted) setState(() => _placed = true);
      }
    } finally {
      _busy = false;
      if (_dirty) {
        _dirty = false;
        _syncNode();
      }
    }
  }

  // ───────────── Pinch (resize) ─────────────
  void _onPointerDown(PointerDownEvent e) {
    _pointers[e.pointer] = e.position;
    if (_pointers.length == 2) {
      _pinchStartDist = _distance();
      _pinchStartScale = _scale;
    }
  }

  void _onPointerMove(PointerMoveEvent e) {
    _pointers[e.pointer] = e.position;
    if (_pointers.length != 2 || _locked || !_placed) return;
    final start = _pinchStartDist;
    if (start == null || start == 0) return;

    setState(() {
      _scale =
          (_pinchStartScale * _distance() / start).clamp(_minScale, _maxScale);
    });
    _throttle ??= Timer(const Duration(milliseconds: 150), () {
      _throttle = null;
      _syncNode();
    });
  }

  void _onPointerEnd(PointerEvent e) {
    _pointers.remove(e.pointer);
    if (_pointers.length < 2 && _pinchStartDist != null) {
      _pinchStartDist = null;
      _throttle?.cancel();
      _throttle = null;
      _syncNode();
    }
  }

  double _distance() {
    final pts = _pointers.values.toList();
    return (pts[0] - pts[1]).distance;
  }

  // ───────────── Actions ─────────────
  void _rotate() {
    if (!_placed || _locked) return;
    _rotationDeg = (_rotationDeg + 45) % 360;
    _syncNode();
  }

  /// الـ snapshot بيرجع ImageProvider أو bytes — بنتعامل مع الاتنين
  Future<Uint8List?> _toPngBytes(dynamic snap) async {
    if (snap is Uint8List) return snap;
    if (snap is ImageProvider) {
      final completer = Completer<ui.Image>();
      final stream = snap.resolve(ImageConfiguration.empty);
      late ImageStreamListener l;
      l = ImageStreamListener((info, _) {
        if (!completer.isCompleted) completer.complete(info.image);
        stream.removeListener(l);
      }, onError: (e, _) {
        if (!completer.isCompleted) completer.completeError(e);
        stream.removeListener(l);
      });
      stream.addListener(l);
      final image = await completer.future;
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data?.buffer.asUint8List();
    }
    return null;
  }

  Future<void> _takeShot() async {
    final session = _sessionManager;
    if (session == null) return;
    try {
      final dynamic snap = await session.snapshot();
      final bytes = await _toPngBytes(snap);
      if (bytes == null) throw Exception('empty snapshot');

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

  String? get _sizeLabel {
    if (!_placed) return null;
    final k = _scale / _initialScale;
    final w = widget.widthCm * k;
    final h = widget.heightCm * k;
    if (_unit == ArUnit.inch) {
      return '${(w / 2.54).round()} × ${(h / 2.54).round()} in';
    }
    return '${w.round()} × ${h.round()} cm';
  }

  String get _hint => !_placed
      ? 'Move your phone and tap on the floor'
      : _locked
      ? 'Model is locked'
      : 'Tap floor to move · Pinch to resize';

  @override
  void dispose() {
    _throttle?.cancel();
    _sessionManager?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: Listener(
              behavior: HitTestBehavior.translucent,
              onPointerDown: _onPointerDown,
              onPointerMove: _onPointerMove,
              onPointerUp: _onPointerEnd,
              onPointerCancel: _onPointerEnd,
              child: ARView(
                onARViewCreated: _onArViewCreated,
                planeDetectionConfig:
                PlaneDetectionConfig.horizontalAndVertical,
              ),
            ),
          ),
          if (_flash)
            Positioned.fill(
              child: IgnorePointer(child: Container(color: Colors.white)),
            ),
          Positioned.fill(
            child: ArOverlay(
              productName: widget.productName,
              hint: _hint,
              locked: _locked,
              unit: _unit,
              sizeLabel: _sizeLabel,
              onClose: () => Navigator.of(context).pop(),
              onRotate: _rotate,
              onUnitChanged: (u) => setState(() => _unit = u),
              onToggleLock: () => setState(() => _locked = !_locked),
              onCapture: _takeShot,
              onAddToCart: _addToCart,
            ),
          ),
          if (_sessionError != null)
            Positioned.fill(
              child: _SessionErrorOverlay(
                message: _sessionError!,
                onUseRoomPhoto: _openRoomPhotoFallback,
                onClose: () => Navigator.of(context).pop(),
              ),
            ),
        ],
      ),
    );
  }
}

class _SessionErrorOverlay extends StatelessWidget {
  const _SessionErrorOverlay({
    required this.message,
    required this.onUseRoomPhoto,
    required this.onClose,
  });

  final String message;
  final VoidCallback onUseRoomPhoto;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withValues(alpha: 0.78),
      padding: EdgeInsets.symmetric(horizontal: 24.w),
      alignment: Alignment.center,
      child: Container(
        padding: EdgeInsets.all(24.w),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(24.r),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.view_in_ar_outlined, size: 52.w, color: AppColors.error),
            SizedBox(height: 14.h),
            Text(
              'AR Camera Unavailable',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 19.sp,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14.sp,
                height: 1.4,
                color: AppColors.textSecondary,
              ),
            ),
            SizedBox(height: 20.h),
            ElevatedButton.icon(
              onPressed: onUseRoomPhoto,
              icon: const Icon(Icons.photo_library_outlined),
              label: const Text('Upload Room Photo'),
            ),
            SizedBox(height: 10.h),
            OutlinedButton(
              onPressed: onClose,
              child: const Text('Close'),
            ),
          ],
        ),
      ),
    );
  }
}