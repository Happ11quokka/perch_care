import 'package:flutter/widgets.dart';

import '../../theme/large_text.dart';
import '../../theme/spacing.dart';

/// 버튼을 같은 폭으로 나란히 둔다. 큰 글씨에서는 낱말이 끊기지 않게 위아래로 쌓는다.
class PerchEqualRow extends StatelessWidget {
  const PerchEqualRow({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (usesTightText(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: children,
      );
    }
    return Row(
      spacing: AppSpacing.sm,
      children: [for (final child in children) Expanded(child: child)],
    );
  }
}
