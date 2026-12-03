import 'package:flutter/material.dart';
import 'package:arcore_flutter_plus/arcore_flutter_plus.dart';
import 'package:vector_math/vector_math_64.dart' as vector;

class ArCameraView extends StatefulWidget {
  final String modelPath;
  final String productName;

  const ArCameraView({
    super.key,
    required this.modelPath,
    this.productName = 'AR Preview',
  });

  @override
  State<ArCameraView> createState() => _ArCameraViewState();
}

class _ArCameraViewState extends State<ArCameraView> {
  ArCoreController? arController;

  static const String _nodeName = 'product_model';
  bool modelPlaced = false;

  bool get _isNetwork => widget.modelPath.startsWith('http');

  void onARViewCreated(ArCoreController controller) {
    arController = controller;
    arController?.onPlaneTap = onPlaneTap;
  }

  void onPlaneTap(List<ArCoreHitTestResult> hits) {
    if (hits.isEmpty || modelPlaced) return;
    addModel(hits.first.pose.translation);
  }

  Future<void> addModel(vector.Vector3 position) async {
    final node = ArCoreReferenceNode(
      name: _nodeName,
      // لو الموديل من الإنترنت بنستخدم objectUrl، لو asset بنستخدم object3DFileName
      objectUrl: _isNetwork ? widget.modelPath : null,
      object3DFileName: _isNetwork
          ? null
          : widget.modelPath.replaceFirst('assets/', ''),
      position: position,
      scale: vector.Vector3(0.5, 0.5, 0.5),
    );

    await arController!.addArCoreNode(node);

    if (mounted) setState(() => modelPlaced = true);
  }

  Future<void> resetModel() async {
    if (modelPlaced) {
      await arController?.removeNode(nodeName: _nodeName);
    }
    if (!mounted) return;
    setState(() => modelPlaced = false);
  }

  @override
  void dispose() {
    arController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.productName)),
      body: Stack(
        children: [
          ArCoreView(
            onArCoreViewCreated: onARViewCreated,
            enableTapRecognizer: true,
          ),
          Positioned(
            top: 20,
            left: 20,
            right: 20,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                modelPlaced
                    ? 'Model placed successfully'
                    : 'Move your phone and tap on the floor',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ),
          if (modelPlaced)
            Positioned(
              bottom: 30,
              left: 20,
              right: 20,
              child: ElevatedButton.icon(
                onPressed: resetModel,
                icon: const Icon(Icons.refresh),
                label: const Text('Remove'),
              ),
            ),
        ],
      ),
    );
  }
}