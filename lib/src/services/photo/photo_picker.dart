import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:image_picker/image_picker.dart';

import '../../models/photo_check.dart' show PhotoAccessDeniedException;

/// AI에게 보낼 사진 한 장을 받는다. 앱의 저장 공간에는 남기지 않는다.
class PhotoPicker {
  PhotoPicker({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  /// 취소하면 null, 권한이 없으면 [PhotoAccessDeniedException].
  Future<Uint8List?> pick({required bool fromCamera}) async {
    final XFile? photo;
    try {
      // 크기를 줄이면 HEIC도 JPEG로 바뀌어 온다. 촬영 위치도 요청하지 않는다.
      photo = await _picker.pickImage(
        source: fromCamera ? ImageSource.camera : ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 85,
        requestFullMetadata: false,
      );
    } on PlatformException catch (e) {
      // camera_access_denied, camera_access_restricted, photo_access_denied …
      if (e.code.contains('_access_')) throw const PhotoAccessDeniedException();
      rethrow;
    }
    if (photo == null) return null;
    try {
      return await photo.readAsBytes();
    } finally {
      await _deleteCopies(photo.path);
    }
  }

  /// image_picker가 앱의 임시 폴더에 만든 사본을 지운다. 앨범의 원본은 그대로다.
  static Future<void> _deleteCopies(String path) async {
    try {
      final copy = File(path);
      await copy.delete();
      // 안드로이드는 앨범에서 고른 사진을 `{cache}/{uuid}/{이름}`에 옮긴 뒤
      // `{cache}/scaled_{이름}`으로 줄여서 준다. 앞의 것은 알려 주지 않는다.
      final name = copy.uri.pathSegments.last;
      if (!name.startsWith('scaled_')) return;
      final original = name.substring('scaled_'.length);
      await for (final folder in copy.parent.list(followLinks: false)) {
        if (folder is! Directory) continue;
        final file = File('${folder.path}/$original');
        if (await file.exists()) await file.delete();
      }
    } catch (e) {
      debugPrint('[PhotoPicker] cleanup failed: ${e.runtimeType}');
    }
  }
}
