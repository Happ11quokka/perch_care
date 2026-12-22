import 'package:flutter/rendering.dart';

/// 지금 그려진 화면에서 글자가 잘렸거나 낱말 가운데에서 끊긴 곳.
///
/// [isUserText]는 이름처럼 사용자가 쓴 글이다. 얼마나 길지 알 수 없어 잘려도 된다.
List<String> textProblems({bool Function(String text)? isUserText}) {
  final problems = <String>{};
  void visit(RenderObject object) {
    if (object is RenderParagraph && object.hasSize) {
      final text = object.text.toPlainText(includeSemanticsLabels: false);
      if (object.didExceedMaxLines && !(isUserText?.call(text) ?? false)) {
        problems.add('cut: "$text" ${object.size}');
      }
      final broken = _brokenWord(object, text);
      // 주소나 띄어 쓰지 않은 긴 글은 한 줄에 들어갈 수 없다.
      if (broken != null && broken.length <= 15) {
        problems.add('broken word: "$broken" in "$text" ${object.size}');
      }
    }
    object.visitChildrenForSemantics(visit);
  }

  for (final view in RendererBinding.instance.renderViews) {
    visit(view);
  }
  return problems.toList();
}

final _letter = RegExp(r'[A-Za-z가-힣]');

/// 줄이 바뀌는 자리의 앞뒤가 모두 글자면 낱말이 끊긴 것이다.
/// 한국어는 낱말 안에서 줄이 바뀌는 것이 보통이라, 한 줄에 두 글자도 못 들어갈 때만 본다.
String? _brokenWord(RenderParagraph paragraph, String text) {
  if (text.length < 3 || text.contains('\uFFFC')) return null;
  final painter = TextPainter(
    text: paragraph.text,
    textAlign: paragraph.textAlign,
    textDirection: paragraph.textDirection,
    textScaler: paragraph.textScaler,
    maxLines: paragraph.maxLines,
    locale: paragraph.locale,
    strutStyle: paragraph.strutStyle,
    textWidthBasis: paragraph.textWidthBasis,
    textHeightBehavior: paragraph.textHeightBehavior,
  )..layout(maxWidth: paragraph.constraints.maxWidth);
  final ends = <int>[];
  for (var at = 0; at < text.length;) {
    final line = painter.getLineBoundary(TextPosition(offset: at));
    if (line.end <= at) break;
    ends.add(line.end);
    at = line.end;
  }
  painter.dispose();
  var previous = 0;
  for (final end in ends) {
    if (end >= text.length) break;
    final before = text[end - 1], after = text[end];
    if (_letter.hasMatch(before) && _letter.hasMatch(after)) {
      final latin = before.codeUnitAt(0) < 128 && after.codeUnitAt(0) < 128;
      if (latin || end - previous <= 1) {
        final from = text.lastIndexOf(RegExp(r'\s'), end - 1) + 1;
        final to = text.indexOf(RegExp(r'\s'), end);
        return text.substring(from, to < 0 ? text.length : to);
      }
    }
    previous = end;
  }
  return null;
}

/// 누를 수 있는데 이름이 없거나, 누르는 자리가 [minimum]보다 작은 곳.
/// 화면 끝에 걸려 일부만 보이는 것은 크기를 보지 않는다.
///
/// [hasNoRoom]은 자리가 없어 작을 수밖에 없는 곳의 이름이다.
List<String> tapTargetProblems({
  double minimum = 44,
  bool Function(String name)? hasNoRoom,
}) {
  final problems = <String>{};
  for (final view in RendererBinding.instance.renderViews) {
    final root = view.owner?.semanticsOwner?.rootSemanticsNode;
    if (root == null) continue;
    final screen = Offset.zero & view.size;
    final pixels = view.configuration.devicePixelRatio;
    void visit(SemanticsNode node, Matrix4 toScreen) {
      final transform = node.transform == null
          ? toScreen
          : (toScreen.clone()..multiply(node.transform!));
      if (!node.isMergedIntoParent && !node.isInvisible) {
        final data = node.getSemanticsData();
        final rect = MatrixUtils.transformRect(transform, node.rect);
        final tappable = data.hasAction(SemanticsAction.tap) ||
            data.hasAction(SemanticsAction.longPress);
        final hidden = data.flagsCollection.isHidden;
        if (tappable && !hidden) {
          final name = [data.label, data.value, data.hint, data.tooltip]
              .firstWhere((text) => text.trim().isNotEmpty, orElse: () => '');
          if (name.isEmpty) problems.add('no name: $rect');
          final whole = rect.left >= 0 &&
              rect.top > screen.top &&
              rect.right <= screen.right &&
              rect.bottom < screen.bottom &&
              !_scrolledPartlyAway(node);
          if (whole &&
              !data.flagsCollection.isLink &&
              !(hasNoRoom?.call(name) ?? false) &&
              (rect.width < minimum - .01 || rect.height < minimum - .01)) {
            problems.add('small: "${name.replaceAll('\n', ' ')}" '
                '${rect.width.toStringAsFixed(0)}x${rect.height.toStringAsFixed(0)}');
          }
        }
      }
      node.visitChildren((child) {
        visit(child, transform);
        return true;
      });
    }

    visit(root, Matrix4.diagonal3Values(1 / pixels, 1 / pixels, 1));
  }
  return problems.toList();
}

bool _scrolledPartlyAway(SemanticsNode node) {
  final clip = node.parentPaintClipRect;
  if (clip == null) return false;
  return node.rect.top <= clip.top ||
      node.rect.bottom >= clip.bottom ||
      node.rect.left <= clip.left ||
      node.rect.right >= clip.right;
}
