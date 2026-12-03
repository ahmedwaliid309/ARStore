// ══════════════════════════════════════════════════════════
//  الشاشة    : AR View (الواقع المعزز (مؤجل))
//  المسؤول   : أحمد وليد
//  الـ Branch  : feature/ar-view
//  الملف     : lib/features/ar_view/ar_view_screen.dart
// ══════════════════════════════════════════════════════════
//  المطلوب:
//    - ⏸ مؤجل لحد ما نخلص باقي التطبيق
//    - تجربة model_viewer_plus و ar_flutter_plugin على موبايل حقيقي
//    - المجسمات .glb في assets/models (كل واحد أقل من 5MB)
//
//  قواعد: شغلك جوه فولدر الشاشة بس. ممنوع تعدّل في core/ أو main.dart أو
//  pubspec.yaml (وليد بس). الألوان من AppColors، والأحجام بـ .w .h .r .sp،
//  والتنقل من AppRoutes. الطلبات في initState (مش build).
// ══════════════════════════════════════════════════════════
import 'package:flutter/material.dart';
import 'package:decora/core/widgets/placeholder_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/material.dart';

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

  String? _modelPath;
  String _productName = 'AR Preview';
  bool _productError = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    setState(() {
      loading = true;
      _productError = false;
    });

    // بنشغل الاتنين مع بعض
    await Future.wait([_loadProduct(), _checkAr()]);

    if (!mounted) return;
    setState(() => loading = false);
  }


  Future<void> _loadProduct() async {
    try {

      _modelPath = 'assets/models/sofa_shaded.glb';
      _productName = 'Sofa';

      if (_modelPath == null || _modelPath!.isEmpty) {
        _productError = true;
      }
    } catch (_) {
      _productError = true;
    }
  }

  Future<void> _checkAr() async {
    final result = await ARService.checkAndRequestInstall();
    status = result;
  }

  Future<void> checkDevice() async {
    setState(() => loading = true);
    await _checkAr();
    if (!mounted) return;
    setState(() => loading = false);
  }

  void openAR() {
    final model = _modelPath;
    if (model == null) return;

    if (status == ARStatus.supported) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ArCameraView(
            modelPath: model,
            productName: _productName,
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
    final model = _modelPath;
    if (model == null) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RoomPhotoView(modelPath: model),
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
      appBar: AppBar(title: Text(_productName)),
      body: loading
          ? const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 20),
            Text('Checking AR availability...'),
          ],
        ),
      )
          : _productError
          ? Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline,
                  size: 70, color: Colors.red),
              const SizedBox(height: 20),
              const Text(
                'Could not load this product',
                style: TextStyle(
                    fontSize: 21, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _init,
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),
      )
          : Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              status == ARStatus.supported
                  ? Icons.check_circle_outline
                  : Icons.info_outline,
              size: 70,
              color: status == ARStatus.supported
                  ? Colors.green
                  : Colors.orange,
            ),
            const SizedBox(height: 20),
            Text(
              statusTitle,
              style: const TextStyle(
                  fontSize: 21, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(statusDescription, textAlign: TextAlign.center),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: openAR,
                child: Text(status == ARStatus.supported
                    ? 'Start AR'
                    : 'Try AR'),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton.icon(
                onPressed: openUpload,
                icon: const Icon(Icons.image),
                label: const Text('Upload Room Photo'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
