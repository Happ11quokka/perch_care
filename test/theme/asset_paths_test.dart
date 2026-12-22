import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('코드에 적힌 그림이 모두 있다', () {
    final missing = [
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File && file.path.endsWith('.dart'))
          for (final match in RegExp(r"'(assets/[^'$]+\.\w+)'")
              .allMatches(file.readAsStringSync()))
            if (!File(match[1]!).existsSync()) '${file.path}: ${match[1]}',
    ];
    expect(missing, isEmpty);
  });

  test('이름을 이어 붙여 여는 그림의 폴더가 있고 앱에 담긴다', () {
    final bundled = File('pubspec.yaml').readAsStringSync();
    final folders = {
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File && file.path.endsWith('.dart'))
          for (final match in RegExp(r"'(assets/[a-z_/]+/)[a-z_]*\$")
              .allMatches(file.readAsStringSync()))
            match[1]!,
    };
    expect(folders, contains('assets/images/mood/'));
    for (final folder in folders) {
      expect(Directory(folder).existsSync(), isTrue, reason: folder);
      expect(bundled, contains('- $folder\n'));
    }
  });
}
