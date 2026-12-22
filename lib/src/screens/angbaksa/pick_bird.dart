import 'package:flutter/material.dart';

import '../../theme/spacing.dart';
import '../../widgets/perch/perch.dart';

/// 두 마리와 이야기하는 중에 한 마리에게만 하는 일의 새를 고른다. 한 마리면 묻지 않는다.
/// 고른 새의 ID, 닫으면 null.
Future<String?> pickBird(
  BuildContext context,
  List<({String id, String name})> birds, {
  required String title,
}) async {
  if (birds.length == 1) return birds.single.id;
  return showPerchBottomSheet<String>(
    context,
    builder: (sheet) => PerchBottomSheet(
      title: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          for (final bird in birds)
            PerchButton.secondary(
              label: bird.name,
              onPressed: () => Navigator.of(sheet).pop(bird.id),
            ),
        ],
      ),
    ),
  );
}
