import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';

class RoomPhotoView extends StatefulWidget {
  final String modelPath;

  const RoomPhotoView({super.key, required this.modelPath});

  @override
  State<RoomPhotoView> createState() => _RoomPhotoViewState();
}

class _RoomPhotoViewState extends State<RoomPhotoView> {
  File? roomImage;
  final ImagePicker picker = ImagePicker();

  Offset modelPosition = const Offset(20, 100);

  static const double modelSize = 380;
  static const double handleSize = 42;

  Future<void> pickRoomImage(ImageSource source) async {
    try {
      final XFile? image =
      await picker.pickImage(source: source, imageQuality: 90);

      if (image == null || !mounted) return;

      setState(() {
        roomImage = File(image.path);
        modelPosition = const Offset(20, 100);
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open camera or gallery')),
      );
    }
  }

  void showImageOptions() {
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
                pickRoomImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Choose from Gallery'),
              onTap: () {
                Navigator.pop(context);
                pickRoomImage(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 48,
        title: const Text('Room Preview'),
        actions: [
          if (roomImage != null)
            IconButton(
              onPressed: showImageOptions,
              icon: const Icon(Icons.image_outlined),
              tooltip: 'Change Room Photo',
            ),
        ],
      ),
      body: roomImage == null
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.add_photo_alternate_outlined, size: 80),
            const SizedBox(height: 16),
            const Text('Add a photo of your room'),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => pickRoomImage(ImageSource.camera),
              icon: const Icon(Icons.camera_alt),
              label: const Text('Take Photo'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => pickRoomImage(ImageSource.gallery),
              icon: const Icon(Icons.photo_library),
              label: const Text('Choose from Gallery'),
            ),
          ],
        ),
      )
          : LayoutBuilder(
        builder: (context, constraints) {
          final minX = -(modelSize - handleSize) / 2;
          final maxX = constraints.maxWidth -
              handleSize -
              (modelSize - handleSize) / 2;
          final minY = -modelSize;
          final maxY = constraints.maxHeight - modelSize - handleSize;

          final safePosition = Offset(
            modelPosition.dx.clamp(minX, maxX),
            modelPosition.dy.clamp(minY, maxY),
          );

          return Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned.fill(
                child: Image.file(roomImage!, fit: BoxFit.contain),
              ),
              Positioned(
                left: safePosition.dx,
                top: safePosition.dy,
                child: SizedBox(
                  width: modelSize,
                  height: modelSize + handleSize,
                  child: Stack(
                    children: [
                      SizedBox(
                        width: modelSize,
                        height: modelSize,
                        child: ModelViewer(
                          src: widget.modelPath,
                          backgroundColor: Colors.transparent,
                          cameraControls: true,
                          autoRotate: false,
                          ar: false,
                        ),
                      ),
                      Positioned(
                        bottom: 0,
                        left: (modelSize - handleSize) / 2,
                        child: GestureDetector(
                          onPanUpdate: (details) {
                            setState(() {
                              modelPosition = Offset(
                                (modelPosition.dx + details.delta.dx)
                                    .clamp(minX, maxX),
                                (modelPosition.dy + details.delta.dy)
                                    .clamp(minY, maxY),
                              );
                            });
                          },
                          child: Container(
                            width: handleSize,
                            height: handleSize,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: Colors.black54, width: 1.5),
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
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}