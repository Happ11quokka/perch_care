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
}
