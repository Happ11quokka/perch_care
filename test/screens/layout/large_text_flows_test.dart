// 320 너비에 글자가 두 배여도 주요 흐름을 끝까지 갈 수 있는지, 지나는 화면과 시트마다
// 잘리거나 낱말이 끊긴 글자와 이름 없는 버튼이 없는지 세 언어로 확인한다.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:perch_care/l10n/app_localizations.dart';
import 'package:perch_care/src/models/app_feature.dart';
import 'package:perch_care/src/models/body_shape.dart';
import 'package:perch_care/src/models/first_use.dart';
import 'package:perch_care/src/models/health_check_record.dart';
import 'package:perch_care/src/models/photo_check.dart';
import 'package:perch_care/src/models/health_state.dart';
import 'package:perch_care/src/models/registered_food.dart';
import 'package:perch_care/src/models/shelter_reading.dart';
import 'package:perch_care/src/models/weight_record.dart';
import 'package:perch_care/src/router/app_router.dart';
import 'package:perch_care/src/router/route_helpers.dart';
import 'package:perch_care/src/router/route_paths.dart';
import 'package:perch_care/src/router/routes/first_use_routes.dart';
import 'package:perch_care/src/router/routes/shelter_routes.dart';
import 'package:perch_care/src/screens/food/nutrient_text.dart';
import 'package:perch_care/src/view_models/first_use/first_use_view_model.dart';
import 'package:perch_care/src/widgets/perch/perch.dart';

import '../../support/fake_consultations.dart';
import '../../support/screen_checks.dart';
import '../support/first_use_fakes.dart';
import 'layout_harness.dart';

void main() {
  setUpAll(setUpLayoutTests);

  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final language in ['ko', 'en', 'zh']) {
    group(language, () => _flows(language));
  }
}

void _flows(String language) {
  final l10n = lookupAppLocalizations(Locale(language));

  Future<void> start(WidgetTester tester, LayoutWorld world, String path) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(320, 568);
    addTearDown(tester.view.reset);
    final container = layoutContainer(world);
    if (world.firstUse != null) {
      await container.read(firstUseViewModelProvider.notifier).resume();
    }
    final router = GoRouter(
      navigatorKey: rootNavigatorKey,
      routes: AppRouter.router.configuration.routes,
      initialLocation: path,
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(layoutApp(
      router,
      language: language,
      scale: 2,
      container: container,
    ));
    await tester.settle();
  }

  testWidgets('첫 사용: 약관, 이름, 새 등록, 첫 체중, 알림', (tester) async {
    final world = LayoutWorld(
      firstUse: FakeFirstUseRepository(step: FirstUseStep.terms),
      features: const {},
    );
    await start(tester, world, firstUsePath);
    await tester.tapText(l10n.terms_agreeAll);
    await tester.tapText(l10n.terms_agreeAndContinue);
    await tester.type('Layout user');
    await tester.tapText(l10n.birdRegister_next);
    await tester.type('Bird layout-pet');
    await tester.tapText(l10n.birdRegister_next);
    await tester.tapText(l10n.birdRegister_speciesUnknown);
    await tester.tapText(l10n.birdRegister_next);
    await tester.tapText(l10n.birdRegister_birthUnsure);
    await tester.tapText(l10n.birdRegister_roughOneToThree);
    await tester.tapText(l10n.birdRegister_next);
    await tester.tapText(l10n.birdRegister_skip);
    await tester.tapText(l10n.birdRegister_firstWeight);
    await tester.tapText(l10n.common_save);
    expect(world.weights, hasLength(1));

    await tester.settle(20);
    await tester.tapText(l10n.notificationPermission_allow);
    expect(world.firstUse!.asked, isTrue);
    await tester.finish();
  });

  testWidgets('바뀐 약관에 다시 동의', (tester) async {
    final world = LayoutWorld(
      firstUse: FakeFirstUseRepository(step: FirstUseStep.reagree),
    );
    await start(tester, world, firstUsePath);
    await tester.tapText(l10n.terms_agreeAll);
    await tester.tapText(l10n.terms_agreeAndContinue);
    expect(world.firstUse!.consent, isNotNull);
    await tester.finish();
  });

  testWidgets('체중, 사료 등록, 사료, 메모', (tester) async {
    final world = LayoutWorld();
    await start(tester, world, RoutePaths.records);
    await tester.tapText(l10n.records_recordWeight);
    await tester.tapText('+0.1');
    await tester.tapText(l10n.common_save);
    expect(world.weights, hasLength(1));
    await tester.settle(20);
    await tester.tapText(l10n.birdRegister_later); // 알림 권유

    await tester.tapText(l10n.records_recordFood);
    await tester.tapText(l10n.foodSheet_addFood);
    await tester.tapText(l10n.foodLabel_take);
    await tester.tapLabel(l10n.photo_shutter);
    await tester.type('www');
    await tester.tapText(l10n.common_save);
    // 등록하면 바로 양을 고른다. 다이얼은 화면 읽기로도 맞춘다.
    final wheel = find.semantics.byLabel(l10n.a11y_foodWheel);
    final before = wheel.evaluate().single.value;
    tester.semantics.performAction(wheel, SemanticsAction.increase);
    await tester.settle();
    expect(wheel.evaluate().single.value, isNot(before));
    await tester.tapText(l10n.common_save);
    await tester.tapText(l10n.records_writeMemo);
    await tester.tapText(l10n.mood_sick);
    await tester.type('www');
    await tester.tapText(l10n.common_save);
    expect(find.text(l10n.records_doneToday('Bird layout-pet')), findsOneWidget);
    await tester.finish();
  });

  testWidgets('날짜 상세, 그래프, 그날의 사진으로 앵박사에게 묻기', (tester) async {
    final today = DateUtils.dateOnly(DateTime.now());
    final world = LayoutWorld()
      ..weights.addAll([
        for (var i = 0; i < 40; i += 4)
          WeightRecord(
            id: 'w$i',
            petId: layoutPet.id,
            date: DateTime(today.year, today.month, today.day - i),
            weight: 1038.6 + i,
            recordedHour: 9,
            recordedMinute: 0,
            createdAt: today,
          ),
      ]);
    await start(tester, world, RoutePaths.records);
    await tester.tapText(l10n.dayDetail_openToday);
    await tester.tapLabel(RegExp(RegExp.escape(l10n.dayDetail_more('@')).replaceFirst('@', '.*')));
    await tester.tapText(l10n.common_edit);
    await tester.tapText(l10n.common_save);
    for (final period in [l10n.graph_month, l10n.graph_all]) {
      await tester.tapText(period);
    }

    // 그날의 '사진 추가'에서 찍은 결과를 붙여 앵박사에게 묻는다.
    world.consultations.answer = (id, text) async => answeredJson(
          conversationJson('new', {layoutPet.id: layoutPet.name}),
          questionJson(id, text),
          answerJson('answer', text: 'www'),
        );
    await tester.tapText(l10n.dayDetail_addPhoto);
    await tester.tapLabel(l10n.photo_shutter);
    await tester.tapText(l10n.photo_askMore);
    await tester.type('www');
    await tester.tapLabel(l10n.a11y_sendMessage);
    expect(world.consultations.asked.single.photo, layoutPhotoCheck.id);
    await tester.finish();
  });

  testWidgets('사진으로 앵박사에게 묻기', (tester) async {
    final world = LayoutWorld();
    world.consultations.answer = (id, text) async => answeredJson(
          conversationJson('new', {layoutPet.id: layoutPet.name}),
          questionJson(id, text),
          answerJson('answer', answer: {
            'headline': 'www',
            'from_records': <Object>[],
            'care': ['www'],
            'see_vet': ['www'],
          }),
        );
    await start(tester, world, RoutePaths.angbaksa);
    await tester.tapLabel(l10n.angbaksa_photo);
    await tester.tapLabel(l10n.photo_shutter);
    await tester.tapText(RegExp('${l10n.photo_change}\$'));
    await tester.tapText(l10n.photo_targetName('eye'));
    await tester.tapText(l10n.photo_askMore);
    await tester.type('www');
    await tester.tapLabel(l10n.a11y_sendMessage);
    expect(world.consultations.asked.single.photo, layoutPhotoCheck.id);
    expect(find.text('www'), findsWidgets);

    // 답을 기다리는 동안과 받지 못했을 때.
    world.consultations.answer =
        (_, _) => Completer<Map<String, dynamic>>().future;
    await tester.type('www');
    await tester.tapLabel(l10n.a11y_sendMessage);
    await tester.tapTooltip(l10n.friend_more);
    await tester.tapText(l10n.angbaksa_delete);
    await tester.tapText(l10n.common_delete);
    await tester.finish();
  });

  testWidgets('바로 전화할 사진: 결과에서 병원 찾기, 위급 안내의 끝까지', (tester) async {
    final world = LayoutWorld()
      ..photoOutcome = PhotoChecked(HealthCheckRecord(
        id: 'check-2',
        petId: layoutPet.id,
        mode: 'droppings',
        status: 'warning',
        checkedAt: DateTime(2026, 12, 9),
        result: {
          'wording': 'observed',
          'target': 'droppings',
          'advice': 'call_now',
          'findings': const [
            {'code': 'feces_red', 'observation': 'www'},
          ],
          'recommendations': [l10n.photo_noticeCallNow],
        },
      ));
    await start(tester, world, RoutePaths.angbaksa);
    await tester.tapLabel(l10n.angbaksa_photo);
    await tester.tapLabel(l10n.photo_shutter);
    expect(find.text(l10n.photo_callNowTitle), findsOneWidget);
    await tester.tapText(l10n.emergency_button);
    await tester.ensureVisible(
      find.text(l10n.emergency_onTheWay.split('\n').last),
    );
    await tester.settle();
    await tester.tapText(l10n.common_close);
    await tester.tapText(l10n.angbaksa_findHospital);
    await tester.finish();
  });

  testWidgets('병원 방문 요약 보내기', (tester) async {
    await start(tester, LayoutWorld(), RoutePaths.vetSummary);
    await tester.tapText(l10n.report_vetShareButton);
    await tester.finish();
  });

  testWidgets('기록 내보내기', (tester) async {
    final world = LayoutWorld();
    await start(tester, world, '${RoutePaths.profile}/settings');
    await tester.tapText(l10n.export_title);
    await tester.tapText(l10n.export_periodCustom);
    await tester.tapUnder<PerchButton>(l10n.export_start);
    await tester.tapText(l10n.common_confirm);
    await tester.tapText('CSV');
    await tester.tapText(l10n.export_create);
    await tester.tapText(l10n.export_unsentConfirm);
    expect(world.exported, hasLength(1));
    await tester.finish();
  });

  testWidgets('위급해요에서 병원에 전화하고, 병원을 골라 알린다', (tester) async {
    await start(tester, LayoutWorld(), RoutePaths.angbaksa);
    await tester.tapText(l10n.emergency_button);
    await tester.tapText(l10n.angbaksa_findHospital);
    await tester.tapText(l10n.hospital_call);
    await tester.tapText(l10n.hospital_showAll);
    await tester.tapText('24시 서울종합동물의료센터 영등포타임스퀘어점');
    await tester.tapText(l10n.hospital_directions);
    await tester.back();
    if (language != 'ko') {
      await tester.tapText(l10n.hospital_showDriver);
      await tester.tapText(l10n.common_close);
    }
    await tester.tapText(l10n.hospital_report);
    await tester.tapText(l10n.hospital_reportOther);
    await tester.finish();
  });

  testWidgets('오늘 방문과 전화 상담으로 병원을 찾는다', (tester) async {
    await start(tester, LayoutWorld(), '${RoutePaths.angbaksa}/hospitals');
    await tester.tapText(l10n.hospital_todayVisit);
    expect(find.text(l10n.hospital_todayVisitAsk), findsOneWidget);
    await tester.tapText(l10n.hospital_phoneConsult);
    await tester.tapText('전화로 확인한 조류특수동물의료센터 해운대센텀점');
    expect(find.text(l10n.hospital_visitSameDayCall), findsOneWidget);
    await tester.back();
    await tester.tapText(l10n.hospital_viewMap);
    await tester.finish();
  });

  testWidgets('중국어권에서 도시를 고르고 주소를 복사한다', (tester) async {
    await start(tester, LayoutWorld(), '${RoutePaths.angbaksa}/hospitals');
    await tester.tapText(l10n.hospital_areaChinese);
    await tester.tapText(l10n.hospital_regionCount(
      l10n.hospital_region('chengdu'),
      '1',
    ));
    await tester.tapText(l10n.hospital_openMap);
    await tester.tapText(l10n.hospital_copyAddress);
    await tester.finish();
  });

  testWidgets('지도에서 병원을 고르고, 응급으로 바꾸고, 목록으로 돌아온다', (tester) async {
    await start(tester, LayoutWorld(), '${RoutePaths.angbaksa}/hospitals');
    await tester.tapText(l10n.hospital_viewMap);
    await tester.tapText('핀 h1');
    await tester.tapText(l10n.hospital_directions);
    await tester.back();
    await tester.tapText('빈 곳');
    await tester.tapText(l10n.hospital_emergency);
    await tester.tapText(l10n.hospital_mapShowList);
    await tester.finish();
  });

  testWidgets('친구: 요청 받기, 코드로 찾아 요청하기, 끊기', (tester) async {
    final world = LayoutWorld();
    await start(tester, world, RoutePaths.profile);
    await tester.tapText(l10n.friend_accept);
    await tester.tapText(l10n.friend_add);
    await tester.type('perch-7k3m');
    await tester.tapText(l10n.friend_add);
    await tester.back();
    await tester.tapText('Juno');
    await tester.tapTooltip(l10n.friend_more);
    await tester.tapText(l10n.friend_block);
    await tester.tapText(l10n.common_cancel);
    await tester.tapTooltip(l10n.friend_more);
    await tester.tapText(l10n.friend_unfriend);
    await tester.tapText(l10n.friend_unfriendConfirm);
    await tester.finish();
  });

  testWidgets('설정: 언어, 알림 시간, 계정, 로그아웃 확인', (tester) async {
    await start(tester, LayoutWorld(), '${RoutePaths.profile}/settings');
    await tester.tapText(l10n.settings_language);
    await tester.back();
    await tester.tapText(l10n.notificationSettings_title);
    await tester.tapText(l10n.notificationSettings_reminderTime);
    await tester.back();
    await tester.back();
    await tester.tapText(l10n.profile_logout);
    await tester.tapText(l10n.common_cancel);
    await tester.finish();
  });

  testWidgets('새: 고치기, 사진 결과 지우기, 새 지우기', (tester) async {
    final path = '${RoutePaths.profile}/bird/layout-pet';
    await start(tester, LayoutWorld(), path);
    await tester.tapTooltip(l10n.birdProfile_more);
    await tester.tapText(l10n.birdProfile_edit);
    await tester.tapUnder<TextField>(l10n.birdProfile_species);
    await tester.back();
    await tester.tapUnder<TextField>(l10n.birdRegister_birthLabel);
    await tester.back();
    await tester.tapText(l10n.birdRegister_birthUnsure);
    await tester.back();
    await tester.back();
    await tester.tapTooltip(l10n.birdProfile_more);
    await tester.tapText(l10n.birdProfile_delete);
    await tester.tapText(l10n.common_cancel);
    await tester.finish();
  });

  // 이 검사는 움직임 줄이기를 켜고 돈다.
  for (final (name, birds) in [
    ('한 마리', {'layout-pet': 'Bird layout-pet'}),
    ('두 마리', {'layout-pet': 'Bird layout-pet', 'www': 'www'}),
  ]) {
    testWidgets('앵박사 답을 펼치고 접는다: $name', (tester) async {
      final world = LayoutWorld();
      world.consultations.stored.add(conversationJson('fold', birds, messages: [
        questionJson('q', 'www'),
        answerJson('a', answer: {
          'headline': 'www',
          'from_records': [
            for (final MapEntry(:key, :value) in birds.entries)
              {
                'bird_id': key,
                'name': value,
                'lines': ['www'],
              },
          ],
          'care': ['www'],
          'see_vet': ['www'],
        }),
      ]));
      await start(
        tester,
        world,
        '${RoutePaths.angbaksa}/chat?conversation=fold',
      );
      await tester.unfold(l10n.angbaksa_more, l10n.angbaksa_care);
      await tester.fold(l10n.common_collapse, l10n.angbaksa_care);
      await tester.finish();
    });
  }

  testWidgets('자주 묻는 질문을 펼치고 접는다', (tester) async {
    await start(tester, LayoutWorld(), '${RoutePaths.profile}/faq');
    await tester.unfold(l10n.faq_weightQ, l10n.faq_weightA);
    await tester.fold(l10n.faq_weightQ, l10n.faq_weightA);
    await tester.finish();
  });

  for (final named in [false, true]) {
    testWidgets('새 프로필의 체형, 사진 결과, 사료를 펼치고 접는다: '
        '단계 이름 ${named ? '있음' : '없음'}', (tester) async {
      late final LayoutWorld world;
      final health = LayoutHealth(() => world.weights)
        ..bodyShape = const BodyShape(
          step: BodyStep.justRight,
          weight: 1040.4,
          weightsUsed: 3,
          reference: (min: 900, idealMin: 1000, idealMax: 1100, max: 1200),
        );
      world = LayoutWorld(
        health: health,
        features: {if (named) AppFeature.bodyShapeNames},
        foods: const [
          RegisteredFood(
            id: 'food',
            name: 'www',
            kind: FoodKind.pellet,
            nutrients: {
              Nutrient.protein: NutrientAmount(18, NutrientBound.min),
              Nutrient.phosphorus: NutrientAmount(0.45, NutrientBound.min),
              Nutrient.energy: NutrientAmount(3.5),
            },
          ),
        ],
      )..weights.add(
          WeightRecord(
            petId: 'layout-pet',
            date: DateTime.now(),
            weight: 1040.4,
          ),
        );
      await start(tester, world, '${RoutePaths.profile}/bird/layout-pet');
      for (final (row, inside) in [
        (
          named ? l10n.bodyShape_howTo : l10n.bodyShape_howToMethod,
          l10n.bodyShape_method,
        ),
        (l10n.birdProfile_photo, l10n.birdProfile_photoAll),
        ('www', l10n.nutrient(Nutrient.phosphorus)),
      ]) {
        await tester.unfold(row, inside);
        await tester.fold(row, inside);
      }
      await tester.finish();
    });
  }

  testWidgets('체중 알림마다, 그리고 새의 상태 표시하기', (tester) async {
    late final LayoutWorld world;
    final health = LayoutHealth(() => world.weights);
    world = LayoutWorld(health: health);
    world.weights.add(
      WeightRecord(petId: 'layout-pet', date: DateTime.now(), weight: 1040.4),
    );
    for (final notice in [null, ...HealthNotice.values]) {
      health.notice = notice;
      await start(tester, world, RoutePaths.records);
      await tester.pumpWidget(const SizedBox());
      await start(tester, world, '${RoutePaths.profile}/bird/layout-pet');
      await tester.pumpWidget(const SizedBox());
    }
    health.notice = HealthNotice.bigDrop;
    await start(tester, world, RoutePaths.records);
    await tester.tapText(l10n.healthNotice_mark);
    for (final state in [
      l10n.care_weaning,
      l10n.care_laying,
      l10n.care_plannedLoss,
    ]) {
      await tester.tapText(state);
    }
    await tester.tapText(l10n.common_save);
    expect(health.care?.state, CareState.plannedLoss);
    health.ended = true;
    await tester.tapText(l10n.healthNotice_mark);
    await tester.tapText(l10n.care_vetVisit);
    await tester.tapText(l10n.care_confirm);
    expect(health.visits, isNotEmpty);
    await tester.tapText(l10n.care_undo); // 끝난 감량이 먼저다
    expect(health.ended, isFalse);
    await tester.tapText(l10n.care_undo);
    expect(health.visits, isEmpty);
    await tester.tapText(l10n.care_wrong);
    expect(health.care, isNull);
    await tester.finish();
  });

  testWidgets('쉼터: 뺀 측정 다시 넣기', (tester) async {
    await start(tester, LayoutWorld(), shelterReadingsPath('shelter'));
    await tester.tapLabel(RegExp(RegExp.escape(l10n.dayDetail_more('@')).replaceFirst('@', '.*')));
    await tester.tapText(l10n.shelter_restore);
    await tester.finish();
  });

  testWidgets('쉼터: 오늘 측정, 어느 새인지 묻기, 충전 안내, 기기 정보', (tester) async {
    final now = DateTime.now();
    final reading = ShelterReading(
      id: 'today',
      shelterId: 'shelter',
      date: DateTime(now.year, now.month, now.day),
      hour: 12,
      minute: 10,
      weight: 1040.4,
      petId: 'layout-pet',
    );
    final world = LayoutWorld()
      ..shelterConnected = true
      ..shelterBattery = 72
      ..shelterReadings = [reading]
      ..weights.add(
        WeightRecord(
          id: 'today',
          petId: 'layout-pet',
          date: reading.date,
          weight: reading.weight,
          recordedHour: reading.hour,
          recordedMinute: reading.minute,
          source: 'shelter',
        ),
      );
    await start(tester, world, RoutePaths.records);
    await tester.tapText(
      RegExp(
        RegExp.escape(l10n.shelter_hintMeasured('@', '1040.4'))
            .replaceFirst('@', '.*'),
      ),
    );
    expect(find.text(l10n.shelter_weighAgain), findsOneWidget);
    await tester.pumpWidget(const SizedBox());

    world.shelterQuestions = [
      ShelterQuestion(
        shelterId: 'shelter',
        date: reading.date,
        readings: [reading],
        birds: const [(petId: 'layout-pet', recentWeight: 838.6)],
      ),
    ];
    await start(tester, world, RoutePaths.records);
    await tester.tapText(
      RegExp(RegExp.escape(l10n.shelter_hintAsk('@')).replaceFirst('@', '.*')),
    );
    expect(
      find.textContaining(RegExp(r'Bird layout-pet.*838\.6.*[)）]')),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox());

    world.shelterBattery = 12;
    await start(tester, world, RoutePaths.profile);
    await tester.tapText(l10n.shelter_batteryLow(12));
    await tester.unfold(l10n.shelter_carryTitle, l10n.shelter_carryBody);
    await tester.fold(l10n.shelter_carryTitle, l10n.shelter_carryBody);
    await tester.unfold(l10n.shelter_info, 'LOPI-0001');
    await tester.finish();
  });
}

/// 달력에서 하루를 읽는 이름: "2026년 12월 1일 화요일, 기록 있음".
final _date = RegExp(r'\b20\d\d\b|20\d\d年|20\d\d년');

extension on WidgetTester {
  /// 화면이 바뀔 때마다 지금 보이는 것을 검사한다.
  Future<void> settle([int frames = 8]) async {
    await layoutFrames(this, frames);
    expect(takeException(), isNull);
    expect(
      [
        ...textProblems(isUserText: isLayoutUserText),
        // 달력은 320 너비에 일곱 칸이라 하루가 37이다.
        ...tapTargetProblems(hasNoRoom: (name) => _date.hasMatch(name)),
      ],
      isEmpty,
    );
  }

  Future<void> tapText(Pattern text) => _reachAndTap(
        text is String
            ? find.text(text)
            : find.textContaining(text, findRichText: true),
        '$text',
      );

  /// [button]을 누르면 [inside]가 보이는지, 펼친 것을 끝까지 내려 보며 확인한다.
  Future<void> unfold(String button, String inside) async {
    expect(find.text(inside), findsNothing);
    await tapText(button);
    await ensureVisible(find.text(inside));
    await settle();
    expect(find.text(inside).hitTestable(), findsOneWidget);
  }

  Future<void> fold(String button, String inside) async {
    await tapText(button);
    expect(find.text(inside), findsNothing);
  }

  /// 이름이 [label]인 칸이나 버튼. 글자는 누르는 자리 밖에 있다.
  Future<void> tapUnder<T>(String label) => _reachAndTap(
        find.descendant(
          of: find
              .ancestor(of: find.text(label), matching: find.byType(Column))
              .first,
          matching: find.byType(T),
        ).first,
        label,
      );

  Future<void> tapLabel(Pattern label) =>
      _reachAndTap(find.bySemanticsLabel(label), '$label');

  Future<void> tapTooltip(String text) =>
      _reachAndTap(find.byTooltip(text), text);

  Future<void> _reachAndTap(Finder finder, String name) async {
    // 아래로 끝까지 찾고, 없으면 위로 찾는다.
    for (var i = 0; i < 45 && finder.hitTestable().evaluate().isEmpty; i++) {
      if (finder.evaluate().isNotEmpty) {
        await ensureVisible(finder.last);
      } else {
        final scrollables = find.byType(Scrollable).hitTestable();
        if (scrollables.evaluate().isEmpty) break;
        await drag(scrollables.last, Offset(0, i < 15 ? -300 : 150));
      }
      await pump(const Duration(milliseconds: 100));
    }
    expect(
      finder.hitTestable(),
      findsWidgets,
      reason: '"$name" 버튼에 닿을 수 없다. 화면의 글: '
          '${widgetList<Text>(find.byType(Text)).map((t) => t.data).toList().reversed.take(25).join(' / ')}',
    );
    await tap(finder.hitTestable().last);
    await settle();
  }

  Future<void> type(String text) async {
    await enterText(find.byType(EditableText).first, text);
    await settle();
  }

  Future<void> back() async {
    await binding.handlePopRoute();
    await settle();
  }

  /// 남은 타이머를 비운다.
  Future<void> finish() async {
    await pumpWidget(const SizedBox.shrink());
    await pump(const Duration(seconds: 10));
  }
}
