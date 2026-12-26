import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../api/api_client.dart';

/// 서버에 올린 사진. 로그인한 주인만 받을 수 있다.
///
/// 로그인 정보는 받을 때만 붙이고 캐시의 키에는 넣지 않는다. 그래서 토큰이 바뀌어도 이미
/// 받은 사진을 다시 받지 않는다. 주소에 주인의 번호가 있어 다른 사용자의 사진과 섞이지 않는다.
@immutable
class ServerPhoto extends ImageProvider<ServerPhoto> {
  const ServerPhoto(this.imageUrl);

  /// 화면에 보이는 크기로 줄여서 캐시한다.
  static ImageProvider sized(String imageUrl, int width) =>
      ResizeImage(ServerPhoto(imageUrl), width: width);

  /// 서버가 준 `image_url`: `/uploads/...`
  final String imageUrl;

  @override
  Future<ServerPhoto> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    ServerPhoto key,
    ImageDecoderCallback decode,
  ) =>
      MultiFrameImageStreamCompleter(
        codec: _load(key, decode),
        scale: 1,
        debugLabel: imageUrl,
      );

  static Future<ui.Codec> _load(
    ServerPhoto key,
    ImageDecoderCallback decode,
  ) async {
    try {
      final bytes = await ApiClient.instance
          .getFile(key.imageUrl.replaceFirst('/uploads/', '/photos/'));
      return await decode(await ui.ImmutableBuffer.fromUint8List(bytes));
    } catch (_) {
      // 실패를 기억하지 않아 다음에 그릴 때 다시 받는다.
      scheduleMicrotask(() => PaintingBinding.instance.imageCache.evict(key));
      rethrow;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is ServerPhoto && other.imageUrl == imageUrl;

  @override
  int get hashCode => imageUrl.hashCode;
}
