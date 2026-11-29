import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:stick/services/share_service.dart';

/// Records what the day-14 screen asks for; never touches a platform channel.
class FakeShareService implements ShareService {
  int renders = 0;
  final shared = <String>[];
  int saves = 0;
  bool saveResult = true;

  @override
  Future<File> renderPng(GlobalKey boundaryKey) async {
    renders++;
    return File('stick-day-14.png');
  }

  @override
  Future<void> share(File png, String caption) async => shared.add(caption);

  @override
  Future<bool> save(File png) async {
    saves++;
    return saveResult;
  }
}
