import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perch_care/src/services/photo/server_photo.dart';

/// 지금 화면이 주인만 여는 주소로 받는 사진들의 `image_url`.
List<String> shownServerPhotos(WidgetTester tester) => [
      for (final image in tester.widgetList<Image>(find.byType(Image)))
        if (image.image case ResizeImage(
          imageProvider: ServerPhoto(:final imageUrl)
        ))
          imageUrl,
    ];
