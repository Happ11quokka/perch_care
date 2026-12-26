import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/nearby_shelter.dart' show WifiNetwork;
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/shelter/shelter_setup_view_model.dart';
import '../../widgets/perch/perch.dart';
import 'shelter_step_layout.dart';

/// 집 와이파이 고르기 (Figma D4).
class WifiListStep extends ConsumerWidget {
  const WifiListStep({super.key, required this.state});

  final ShelterSetupState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final viewModel = ref.read(shelterSetupViewModelProvider.notifier);
    final networks = state.networks;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.lg,
      children: [
        ShelterStepTitle(l10n.shelter_wifiTitle, body: l10n.shelter_wifiBody),
        if (state.error != null)
          ShelterStepError(l10n.shelter_errorWifi)
        else if (networks == null)
          const Center(child: SearchingDots())
        else if (networks.isEmpty)
          ShelterStepError(l10n.shelter_wifiNone)
        else ...[
          ShelterRows(
            verticalPadding: AppSpacing.lg,
            children: [
              for (final network in networks)
                _WifiRow(
                  network: network,
                  onTap: () => viewModel.chooseNetwork(network),
                ),
            ],
          ),
          if (networks.any((n) => !n.supported))
            ShelterStepNote(l10n.shelter_wifi5GHz),
        ],
      ],
    );
  }
}

class _WifiRow extends StatelessWidget {
  const _WifiRow({required this.network, required this.onTap});

  final WifiNetwork network;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final usable = network.supported;
    // 고를 수 없는 줄도 까닭을 읽을 수 있어야 해서 text/tertiary 대신 쓴다.
    final color = usable ? AppColors.textPrimary : AppColors.textSecondary;
    return Semantics(
      button: usable,
      child: InkWell(
        onTap: usable ? onTap : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Row(
            spacing: 10,
            children: [
              PerchIcon(PerchIconData.wifi, color: color),
              Expanded(
                child: Text(
                  network.name,
                  style: PerchText.body.copyWith(color: color),
                ),
              ),
              if (usable)
                const PerchIcon(
                  PerchIconData.chevronRight,
                  color: AppColors.textSecondary,
                )
              else
                ShelterStepNote(
                  AppLocalizations.of(context).shelter_wifiUnsupported,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 와이파이 비밀번호 (Figma D4p). 비밀번호는 이 입력칸에만 있고 화면을 떠나면 사라진다.
class WifiPasswordStep extends ConsumerStatefulWidget {
  const WifiPasswordStep({
    super.key,
    required this.state,
    required this.layout,
  });

  final ShelterSetupState state;
  final Widget Function(List<Widget> children, List<Widget> actions) layout;

  @override
  ConsumerState<WifiPasswordStep> createState() => _WifiPasswordStepState();
}

class _WifiPasswordStepState extends ConsumerState<WifiPasswordStep> {
  final _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  void _join() {
    if (_password.text.isEmpty) return;
    FocusScope.of(context).unfocus();
    ref.read(shelterSetupViewModelProvider.notifier).joinWifi(_password.text);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = widget.state;
    final network = state.network!.name;
    return widget.layout(
      [
        ShelterStepTitle(l10n.shelter_wifiPasswordTitle(network)),
        PerchCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.md,
            children: [
              Row(
                spacing: AppSpacing.sm,
                children: [
                  const PerchIcon(PerchIconData.wifi),
                  Expanded(
                    child: Text(
                      network,
                      style: PerchText.body.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              PerchTextField(
                controller: _password,
                hint: l10n.shelter_wifiPasswordHint,
                onSheet: true,
                obscureText: true,
                autofocus: true,
                textInputAction: TextInputAction.done,
                errorText: switch (state.error) {
                  null => null,
                  ShelterSetupError.wifiPassword =>
                    l10n.shelter_errorWifiPassword,
                  _ => l10n.shelter_errorWifi,
                },
                onSubmitted: (_) => _join(),
              ),
            ],
          ),
        ),
        ShelterStepNote(l10n.shelter_wifiPasswordPrivacy),
      ],
      [
        ValueListenableBuilder(
          valueListenable: _password,
          builder: (_, value, _) => PerchButton(
            label: l10n.shelter_connect,
            onPressed: state.busy || value.text.isEmpty ? null : _join,
          ),
        ),
      ],
    );
  }
}
