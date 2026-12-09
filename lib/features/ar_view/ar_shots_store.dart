import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

class ArShot {
  const ArShot({
    required this.file,
    required this.productName,
    required this.createdAt,
    this.productId,
  });

  final File file;
  final String? productId;
  final String productName;
  final DateTime createdAt;
}

/// بيحفظ لقطات الـ AR (الأوضة + الأثاث) في فولدر التطبيق مع بيانات المنتج،
/// وبيعرض القايمة في [shots] (الأحدث الأول).
class ArShotsStore {
  ArShotsStore._();
  static final ArShotsStore instance = ArShotsStore._();

  final ValueNotifier<List<ArShot>> shots =
  ValueNotifier<List<ArShot>>(const []);
  bool _loaded = false;

  Future<Directory> _dir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/ar_shots');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  Future<File> _indexFile() async => File('${(await _dir()).path}/index.json');

  Future<void> load() async {
    if (_loaded) return;
    final dir = await _dir();
    final index = await _indexFile();
    final list = <ArShot>[];
    if (await index.exists()) {
      try {
        final raw = jsonDecode(await index.readAsString()) as List;
        for (final m in raw) {
          final f = File('${dir.path}/${m['file']}');
          if (!await f.exists()) continue;
          list.add(ArShot(
            file: f,
            productId: m['productId'] as String?,
            productName: (m['productName'] as String?) ?? 'AR Shot',
            createdAt: DateTime.tryParse(m['createdAt'] ?? '') ??
                DateTime.fromMillisecondsSinceEpoch(0),
          ));
        }
      } catch (_) {}
    }
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    shots.value = list;
    _loaded = true;
  }

  Future<ArShot> save(
      Uint8List pngBytes, {
        String? productId,
        required String productName,
      }) async {
    await load();
    final dir = await _dir();
    final now = DateTime.now();
    final file = File('${dir.path}/shot_${now.millisecondsSinceEpoch}.png');
    await file.writeAsBytes(pngBytes, flush: true);
    final shot = ArShot(
      file: file,
      productId: productId,
      productName: productName,
      createdAt: now,
    );
    shots.value = [shot, ...shots.value];
    await _persist();
    return shot;
  }

  Future<void> delete(ArShot shot) async {
    if (await shot.file.exists()) await shot.file.delete();
    shots.value =
        shots.value.where((s) => s.file.path != shot.file.path).toList();
    await _persist();
  }

  Future<void> _persist() async {
    final data = shots.value
        .map((s) => {
      'file': s.file.path.split(Platform.pathSeparator).last,
      'productId': s.productId,
      'productName': s.productName,
      'createdAt': s.createdAt.toIso8601String(),
    })
        .toList();
    await (await _indexFile()).writeAsString(jsonEncode(data));
  }
}