import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// 공유 창에 넘길 내보내기 파일. 임시 폴더에 두고 공유가 끝나면 지운다.
///
/// 안드로이드에서는 share_plus가 캐시에 사본을 만들어 받는 앱에 그것을 넘긴다. 공유 창이
/// 닫힌 뒤에도 받는 앱이 읽는 중일 수 있어 사본은 [_readingTime] 뒤에 지운다. 그사이 앱이
/// 꺼지면 다음에 켤 때 지운다.
class ExportFileStore {
  static final instance = ExportFileStore();

  static const _folder = 'record_exports';
  static const _sharedCopies = 'share_plus';
  static const _readingTime = Duration(minutes: 10);

  Timer? _cleanup;

  Future<File> write(String name, Uint8List bytes) async {
    await clear();
    final file = File(p.join((await getTemporaryDirectory()).path, _folder, name));
    await file.parent.create(recursive: true);
    return file.writeAsBytes(bytes, flush: true);
  }

  /// 공유가 끝났다. [mayBeReading]은 다른 앱이 아직 사본을 읽고 있을 수 있다는 뜻이다.
  Future<void> discard({required bool mayBeReading}) async {
    if (!mayBeReading) return clear();
    await _delete(_folder);
    _cleanup?.cancel();
    _cleanup = Timer(_readingTime, clear);
  }

  /// 남은 파일을 모두 지운다. 앱을 켤 때와 로그아웃·탈퇴 때도 부른다.
  Future<void> clear() async {
    _cleanup?.cancel();
    await _delete(_folder);
    await _delete(_sharedCopies);
  }

  Future<void> _delete(String folder) async {
    try {
      final path = p.join((await getTemporaryDirectory()).path, folder);
      await Directory(path).delete(recursive: true);
    } on PathNotFoundException {
      // 지울 것이 없다.
    } catch (e) {
      if (kDebugMode) debugPrint('[ExportFileStore] $e');
    }
  }
}
