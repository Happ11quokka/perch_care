import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:perch_care/src/services/photo/photo_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 카메라를 쓰는 동안 앱이 꺼진 Android를 흉내 낸다: 첫 부탁은 답이 없고 사진은
/// 다음 실행 때 따로 온다.
class _Picker extends Fake implements ImagePicker {
  XFile? lost;

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async =>
      null;

  @override
  Future<LostDataResponse> retrieveLostData() async {
    final file = lost;
    lost = null;
    return file == null ? LostDataResponse.empty() : LostDataResponse(file: file);
  }
}

void main() {
  late _Picker source;
  late File file;

  setUp(() async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final folder = await Directory.systemTemp.createTemp('photo');
    addTearDown(() => folder.delete(recursive: true));
    file = File('${folder.path}/taken.jpg')
      ..writeAsBytesSync(Uint8List.fromList([1, 2]));
    source = _Picker()..lost = XFile(file.path);
  });

  void leftBy(String? purpose, {Duration ago = Duration.zero}) {
    final at = DateTime.now().subtract(ago).millisecondsSinceEpoch;
    SharedPreferences.setMockInitialValues(
      {if (purpose != null) 'photo_being_taken': '$at $purpose'},
    );
  }

  test('앱이 꺼져 돌려받지 못한 사진을 한 번 돌려준다', () async {
    leftBy('check p1');
    final picker = PhotoPicker(picker: source);
    expect(await picker.recover(purpose: 'check p1'), [1, 2]);
    expect(await picker.recover(purpose: 'check p1'), isNull);
    expect(file.existsSync(), isFalse);
  });

  test('다른 새나 다른 데 쓰려던 사진, 오래된 사진은 버린다', () async {
    for (final leave in [
      () => leftBy('check p2'),
      () => leftBy(null),
      () => leftBy('check p1', ago: const Duration(hours: 2)),
    ]) {
      leave();
      file.writeAsBytesSync([1]);
      source.lost = XFile(file.path);
      final picker = PhotoPicker(picker: source);
      expect(await picker.recover(purpose: 'check p1'), isNull);
      expect(file.existsSync(), isFalse);
    }
  });

  test('사진을 돌려받았거나 취소했으면 되찾을 것이 없다', () async {
    leftBy(null);
    final picker = PhotoPicker(picker: source);
    await picker.pick(fromCamera: true, purpose: 'check p1');
    expect((await SharedPreferences.getInstance()).getKeys(), isEmpty);
  });
}
