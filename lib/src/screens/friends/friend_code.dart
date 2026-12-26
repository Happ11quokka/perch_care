import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:share_plus/share_plus.dart';

import '../../../l10n/app_localizations.dart';
import '../../widgets/perch/perch.dart';

Future<void> copyFriendCode(BuildContext context, String code) async {
  await Clipboard.setData(ClipboardData(text: code));
  if (!context.mounted) return;
  PerchToast.show(context, AppLocalizations.of(context).friend_codeCopied);
}

/// 내 코드가 담긴 초대 글을 공유한다.
Future<void> shareFriendCode(BuildContext button, String code) =>
    shareText(button, AppLocalizations.of(button).friend_inviteText(code));

/// 글을 OS 공유 창으로 보낸다. [button]은 누른 버튼의 context다.
Future<void> shareText(BuildContext button, String text) async {
  final box = button.findRenderObject() as RenderBox?;
  await Share.share(
    text,
    // 아이패드는 공유 창을 붙일 자리가 필요하다.
    sharePositionOrigin:
        box == null ? null : box.localToGlobal(Offset.zero) & box.size,
  );
}

/// 다른 사용자가 정한 이름. 없으면 이름이 없다고 적는다.
String personName(AppLocalizations l10n, String? name) =>
    name ?? l10n.friend_noName;
