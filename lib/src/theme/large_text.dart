import 'package:flutter/widgets.dart';

/// 휴대폰의 글자 크기를 많이 키웠는지. 이때는 한 줄에 나란히 두던 것을 위아래로 쌓는다.
bool usesLargeText(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(14) > 18;

/// 글자가 크거나, 조금 키웠는데 화면이 좁아(폭 320) 나란히 둘 자리가 모자란지.
bool usesTightText(BuildContext context) =>
    usesLargeText(context) ||
    MediaQuery.sizeOf(context).width * 14 <
        280 * MediaQuery.textScalerOf(context).scale(14);
