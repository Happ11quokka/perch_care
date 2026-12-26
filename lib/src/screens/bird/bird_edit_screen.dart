import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/pet.dart';
import '../../models/pet_birth.dart';
import '../../providers/today_provider.dart';
import '../../router/navigation_extensions.dart';
import '../../router/route_paths.dart';
import '../../theme/colors.dart';
import '../../theme/durations.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../utils/credential_rules.dart';
import '../../utils/error_handler.dart';
import '../../utils/image_crop_helper.dart';
import '../../view_models/pet/bird_profile_view_model.dart';
import '../../view_models/pet/bird_registration_view_model.dart';
import '../../view_models/pet/breed_name.dart';
import '../../view_models/pet/pet_list_view_model.dart';
import '../../widgets/app_loading.dart';
import '../../widgets/perch/perch.dart';
import '../../widgets/pressable_scale.dart';
import '../pet/registration/birth_answers.dart';
import '../pet/registration/option_tile.dart';
import '../pet/registration/species_step.dart';
import '../profile/bird_age_text.dart';
import '../settings/settings_page.dart';
import 'bird_avatar.dart';
import 'bird_page.dart';

/// 새의 정보 수정 (Figma B3). `openBirdEdit`으로 연다.
class BirdEditScreen extends ConsumerWidget {
  const BirdEditScreen({super.key, required this.petId});

  final String petId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final birds = ref.watch(petListViewModelProvider);
    final bird = birds.valueOrNull?.where((b) => b.id == petId).firstOrNull;
    return BirdPage(
      title: l10n.birdProfile_edit,
      child: bird != null
          ? _Form(bird)
          : birds.isLoading
          ? AppLoading.fullPage()
          : SettingsLoadFailed(
              message: birds.hasError
                  ? l10n.birdProfile_loadFailed
                  : l10n.birdProfile_noBird,
              onRetry: () => ref.invalidate(petListViewModelProvider),
            ),
    );
  }
}

class _Form extends ConsumerStatefulWidget {
  const _Form(this.bird);

  final Pet bird;

  @override
  ConsumerState<_Form> createState() => _FormState();
}

class _FormState extends ConsumerState<_Form> {
  late final _before = BirdInfo.of(widget.bird);
  late var _info = _before;
  late final _name = TextEditingController(text: _before.name);

  // 고르는 값을 보여 주기만 하는 칸들.
  final _species = TextEditingController();
  final _birth = TextEditingController();
  final _adoption = TextEditingController();

  Uint8List? _photo;
  bool _saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _showAnswers();
  }

  @override
  void dispose() {
    for (final field in [_name, _species, _birth, _adoption]) {
      field.dispose();
    }
    super.dispose();
  }

  void _showAnswers() {
    final l10n = AppLocalizations.of(context);
    _species.text = switch (_info.species) {
      KnownBreed(:final breedId, :final label) =>
        ref.read(breedNameProvider((id: breedId, saved: label, l10n: l10n))) ?? '',
      TypedSpecies(:final name) => name,
      UnknownSpecies() => '',
    };
    _birth.text =
        birthText(l10n, _info.birth) ??
        birdAgeText(l10n, _info.birth, ref.read(todayProvider)) ??
        '';
    final adopted = _info.adoptionDate;
    _adoption.text = adopted == null
        ? ''
        : DateFormat.yMMMMd(l10n.localeName).format(adopted);
  }

  void _change(BirdInfo info) {
    if (!mounted) return;
    setState(() => _info = info);
    _showAnswers();
  }

  Future<void> _pickSpecies() async {
    final picked = await showPerchBottomSheet<SpeciesAnswer>(
      context,
      builder: (_) => _SpeciesSheet(_info.species),
    );
    if (picked != null) _change(_info.copyWith(species: picked));
  }

  Future<void> _pickBirth() async {
    final picked = await pickBirthday(context, _info.birth);
    if (picked != null) _change(_info.copyWith(birth: picked));
  }

  Future<void> _pickRoughAge() async {
    final picked = await showPerchBottomSheet<ApproximateAge>(
      context,
      builder: (sheet) {
        final l10n = AppLocalizations.of(sheet);
        return PerchBottomSheet(
          title: l10n.birdRegister_roughTitle,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.sm,
            children: [
              for (final age in ApproximateAge.values)
                OptionTile(
                  label: roughAgeText(l10n, age),
                  selected: false,
                  onTap: () => Navigator.of(sheet).pop(age),
                ),
            ],
          ),
        );
      },
    );
    if (picked == null) return;
    _change(
      _info.copyWith(birth: PetBirth.approximate(picked, DateTime.now())),
    );
  }

  Future<void> _pickAdoption() async {
    final picked = await pickAdoptionDate(context, _info.adoptionDate);
    if (picked == null) return;
    _change(_info.copyWith(adoptionDate: () => picked.date));
  }

  Future<void> _pickPhoto() async {
    final l10n = AppLocalizations.of(context);
    try {
      final file = await ImageCropHelper.pickAndCropImage(context);
      final bytes = await file?.readAsBytes();
      if (bytes != null && mounted) setState(() => _photo = bytes);
    } catch (_) {
      if (mounted) PerchToast.show(context, l10n.profileEdit_photoFailed);
    }
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    String? failed;
    try {
      if (_photo case final photo?) {
        failed = l10n.profileEdit_photoFailed;
        await ref
            .read(birdPhotoViewModelProvider(widget.bird.id).notifier)
            .save(photo);
        failed = null;
      }
      await ref
          .read(birdProfileViewModelProvider(widget.bird.id).notifier)
          .save(_before, _info);
      if (!mounted) return;
      PerchToast.show(context, l10n.profileEdit_saved);
      context.popOrGo(RoutePaths.profile);
    } catch (e) {
      if (!mounted) return;
      PerchToast.show(
        context,
        failed ?? ErrorHandler.getUserMessage(e, l10n),
        duration: AppDurations.snackBarDisplay,
      );
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (_info.species case KnownBreed(:final breedId, :final label)) {
      ref.listen(
        breedNameProvider((id: breedId, saved: label, l10n: l10n)),
        (_, _) => _showAnswers(),
      );
    }
    final quiet = PerchText.caption.copyWith(color: AppColors.textSecondary);
    final genderLabels = [
      ('male', l10n.pet_genderMale),
      ('female', l10n.pet_genderFemale),
      ('unknown', l10n.pet_genderUnknown),
    ];
    final genders = [
      for (final (value, label) in genderLabels)
        OptionTile(
          label: label,
          selected: _info.gender == value,
          centered: true,
          onTap: () => _change(_info.copyWith(gender: value)),
        ),
    ];
    // 한 답이라도 셋으로 나눈 칸에 들어가지 않으면 세로로 쌓는다.
    final tile = (MediaQuery.sizeOf(context).width -
            2 * AppSpacing.lg -
            2 * AppSpacing.sm) /
        3;
    final stacked =
        genderLabels.any((g) => !OptionTile.fits(context, g.$2, tile));

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      children: [
        Semantics(
          container: true,
          button: true,
          label: l10n.profileEdit_changePhoto,
          excludeSemantics: true,
          child: PressableScale(
            onTap: _saving ? null : _pickPhoto,
            child: Column(
              spacing: AppSpacing.sm,
              children: [
                BirdAvatar(bird: widget.bird, picked: _photo),
                Text(l10n.profileEdit_changePhoto, style: quiet),
              ],
            ),
          ),
        ),
        Text(
          l10n.profileEdit_photoNote,
          textAlign: TextAlign.center,
          style: quiet,
        ),
        const SizedBox(height: AppSpacing.xl),
        PerchTextField(
          controller: _name,
          label: l10n.birdEdit_name,
          maxLength: maxNameLength,
          textInputAction: TextInputAction.done,
          onChanged: (name) =>
              setState(() => _info = _info.copyWith(name: name)),
        ),
        const SizedBox(height: AppSpacing.lg),
        PerchTextField(
          controller: _species,
          label: l10n.birdProfile_species,
          hint: l10n.birdEdit_unknown,
          onTap: _pickSpecies,
        ),
        const SizedBox(height: AppSpacing.lg),
        PerchTextField(
          controller: _birth,
          label: l10n.birdRegister_birthLabel,
          hint: l10n.birdEdit_unknown,
          onTap: _pickBirth,
        ),
        QuestionLink(
          label: l10n.birdRegister_birthUnsure,
          color: AppColors.textPrimary,
          showChevron: true,
          onTap: _pickRoughAge,
        ),
        const SizedBox(height: AppSpacing.sm),
        PerchTextField(
          controller: _adoption,
          label: l10n.birdRegister_adoptionTitle,
          hint: l10n.birdRegister_adoptionNone,
          errorText: _info.adoptedBeforeBirth
              ? l10n.birdRegister_adoptionConflict(_adoption.text)
              : null,
          onTap: _pickAdoption,
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          l10n.birdProfile_gender,
          style: PerchText.label.copyWith(color: AppColors.textPrimary),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (stacked)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.sm,
            children: genders,
          )
        else
          Row(
            spacing: AppSpacing.sm,
            children: [for (final tile in genders) Expanded(child: tile)],
          ),
        const SizedBox(height: AppSpacing.lg),
        Text(l10n.birdEdit_stageNote, style: quiet),
        const SizedBox(height: AppSpacing.xl),
        PerchButton(
          label: l10n.common_save,
          onPressed: _saving || !_info.canSave ? null : _save,
        ),
      ],
    );
  }
}

class _SpeciesSheet extends StatefulWidget {
  const _SpeciesSheet(this.selected);

  final SpeciesAnswer selected;

  @override
  State<_SpeciesSheet> createState() => _SpeciesSheetState();
}

class _SpeciesSheetState extends State<_SpeciesSheet> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PerchBottomSheet(
      title: AppLocalizations.of(context).birdProfile_species,
      child: SpeciesPicker(
        query: _query,
        selected: widget.selected,
        onSelect: (answer) => Navigator.of(context).pop(answer),
        onSheet: true,
      ),
    );
  }
}
