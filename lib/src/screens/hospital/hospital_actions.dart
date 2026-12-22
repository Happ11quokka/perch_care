import 'package:flutter/material.dart';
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

/// 지도 앱을 고르는 시트를 연다 (Figma S13).
Future<void> showHospitalDirections(
  BuildContext context,
  WidgetRef ref,
  Hospital hospital,
) async {
  final apps = ref.read(externalAppRepositoryProvider);
  final l10n = AppLocalizations.of(context);
  final installed = await apps.installedMapApps();
  if (!context.mounted) return;

  final app = await showPerchBottomSheet<MapApp>(
    context,
    builder: (context) => PerchBottomSheet(
      title: l10n.hospital_mapTitle,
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
              l10n.hospital_mapSearchNote,
              style: PerchText.bodyS.copyWith(color: AppColors.textSecondary),
            ),
          for (final app in MapApp.values)
            PerchButton.secondary(
              label: switch ((app, installed.contains(app))) {
                (MapApp.kakao, true) => l10n.hospital_mapKakao,
                (MapApp.kakao, false) => l10n.hospital_mapKakaoWeb,
                (MapApp.naver, true) => l10n.hospital_mapNaver,
                (MapApp.naver, false) => l10n.hospital_mapNaverWeb,
              },
              onPressed: () => Navigator.pop(context, app),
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
