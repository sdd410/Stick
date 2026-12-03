import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Renders the day-14 card, shares it through the Android share sheet and
/// saves it through the Storage Access Framework (no storage permission).
class ShareService {
  const ShareService();

  static const _files = MethodChannel('stick/files');

  /// The card is laid out at 360x640, so 3x gives 1080x1920.
  static const pixelRatio = 3.0;
  static const fileName = 'stick-day-14.png';

  /// Captures the RepaintBoundary under [boundaryKey] into a temp PNG.
  Future<File> renderPng(GlobalKey boundaryKey) async {
    final boundary =
        boundaryKey.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: pixelRatio);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      final dir = await getTemporaryDirectory();
      final file = File(p.join(dir.path, fileName));
      await file.writeAsBytes(data!.buffer.asUint8List(), flush: true);
      return file;
    } finally {
      image.dispose();
    }
  }

  /// Instagram can't be pre-filled, so the caption goes to the clipboard
  /// first, then the image goes to the share sheet.
  Future<void> share(File png, String caption) async {
    await Clipboard.setData(ClipboardData(text: caption));
    await SharePlus.instance.share(ShareParams(files: [XFile(png.path)]));
  }

  /// Asks where to save (ACTION_CREATE_DOCUMENT); false if cancelled.
  Future<bool> save(File png) async {
    try {
      final ok = await _files.invokeMethod<bool>('saveImage', {
        'path': png.path,
        'name': fileName,
      });
      return ok ?? false;
    } on PlatformException {
      return false;
    }
  }
}
