import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/hospital.dart';
import '../../providers/repository_providers.dart';
import '../../services/maps/map_links.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/perch/perch.dart';

const _readingTime = Duration(seconds: 4);

/// 전화 앱을 연다. 열 수 없는 기기면 번호를 보여 준다. 번호를 아는 병원에만 쓴다.
Future<void> callHospital(
  BuildContext context,
  WidgetRef ref,
  Hospital hospital,
) async {
  final phone = hospital.phone!;
  final opened = await ref.read(externalAppRepositoryProvider).dial(phone);
  if (opened || !context.mounted) return;
  PerchToast.show(
    context,
    AppLocalizations.of(context).hospital_callFailed(phone),
    duration: _readingTime,
  );
}

/// 이름과 주소를 그곳 말로 복사한다.
Future<void> copyHospitalAddress(
  BuildContext context,
  Hospital hospital,
) async {
  final l10n = AppLocalizations.of(context);
  await Clipboard.setData(
    ClipboardData(text: [hospital.name, ?hospital.address].join('\n')),
  );
  if (!context.mounted) return;
  PerchToast.show(
    context,
    hospital.area == HospitalArea.korea
        ? l10n.hospital_copied
        : l10n.hospital_copiedLocal,
  );
}

/// 지도 앱을 고르는 시트를 연다 (Figma S13).
Future<void> showHospitalDirections(
  BuildContext context,
  WidgetRef ref,
  Hospital hospital,
) async {
  final screen = context;
  final apps = ref.read(externalAppRepositoryProvider);
  final l10n = AppLocalizations.of(context);
  final installed = await apps.installedMapApps();
  if (!context.mounted) return;
  final abroad = hospital.area == HospitalArea.chinese;

  final app = await showPerchBottomSheet<MapApp>(
    context,
    builder: (context) => PerchBottomSheet(
      title: abroad ? l10n.hospital_mapOpenTitle : l10n.hospital_mapTitle,
      actions: [
        PerchButton.text(
          label: l10n.common_cancel,
          onPressed: () => Navigator.pop(context),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          if (hospital.location == null)
            Text(
              abroad ? l10n.hospital_mapSearchCity : l10n.hospital_mapSearchNote,
              style: PerchText.bodyS.copyWith(color: AppColors.textSecondary),
            ),
          for (final app in MapApp.of(hospital.area))
            PerchButton.secondary(
              label: switch ((app, installed.contains(app))) {
                (MapApp.kakao, true) => l10n.hospital_mapKakao,
                (MapApp.kakao, false) => l10n.hospital_mapKakaoWeb,
                (MapApp.naver, true) => l10n.hospital_mapNaver,
                (MapApp.naver, false) => l10n.hospital_mapNaverWeb,
                (MapApp.amap, true) => l10n.hospital_mapAmap,
                (MapApp.amap, false) => l10n.hospital_mapAmapWeb,
                (MapApp.baidu, true) => l10n.hospital_mapBaidu,
                (MapApp.baidu, false) => l10n.hospital_mapBaiduWeb,
                (MapApp.apple, _) => l10n.hospital_mapApple,
              },
              onPressed: () => Navigator.pop(context, app),
            ),
          if (abroad)
            PerchButton.text(
              label: l10n.hospital_copyAddress,
              onPressed: () {
                Navigator.pop(context);
                copyHospitalAddress(screen, hospital);
              },
            ),
        ],
      ),
    ),
  );
  if (app == null) return;
  final opened = await apps.openDirections(app, hospital);
  if (!opened && context.mounted) {
    PerchToast.show(context, l10n.hospital_mapFailed);
  }
}

Future<void> openHospitalLink(
  BuildContext context,
  WidgetRef ref,
  String url,
) async {
  final opened = await ref.read(externalAppRepositoryProvider).openWeb(url);
  if (!opened && context.mounted) {
    PerchToast.show(context, AppLocalizations.of(context).hospital_linkFailed);
  }
}
