/// 사료 종류. 이름은 서버의 `kind` 값과 같다.
enum FoodKind { pellet, seed, formula, treat }

/// 성분표의 항목 8개. 이름은 서버의 `nutrients` 키와 같다.
enum Nutrient {
  protein(NutrientBound.min),
  fat(NutrientBound.min),
  fiber(NutrientBound.max),
  ash(NutrientBound.max),
  calcium(NutrientBound.min),
  phosphorus(NutrientBound.min),
  moisture(NutrientBound.max),
  energy(null);

  const Nutrient(this.usualBound);

  /// 봉지에 보통 적히는 방향. 직접 입력할 때 쓴다.
  final NutrientBound? usualBound;

  /// 이보다 크면 잘못 적은 값이다. 서버 `Nutrients`와 같은 기준이다.
  /// 순수한 지방도 1g에 약 9kcal이라, 열량이 더 크면 kcal/kg을 적은 것이다.
  double get maxValue => this == energy ? 10 : 100;
}

/// 표기된 값이 "이상"인지 "이하"인지.
enum NutrientBound { min, max }

/// 성분표에 적힌 값. 열량은 kcal/g, 나머지는 %다.
class NutrientAmount {
  const NutrientAmount(this.value, [this.bound]);

  factory NutrientAmount.fromJson(Map<String, dynamic> json) => NutrientAmount(
        (json['value'] as num).toDouble(),
        NutrientBound.values.asNameMap()[json['bound']],
      );

  final double value;
  final NutrientBound? bound;

  Map<String, dynamic> toJson() => {
        'value': value,
        if (bound != null) 'bound': bound!.name,
      };
}

/// 서버의 `nutrients`. 모르는 성분은 키가 없다.
Map<Nutrient, NutrientAmount> nutrientsFromJson(Map<String, dynamic> json) => {
      for (final nutrient in Nutrient.values)
        if (json[nutrient.name] case final Map<String, dynamic> amount)
          nutrient: NutrientAmount.fromJson(amount),
    };

/// 등록하려는 사료. 모르는 성분은 [nutrients]에 넣지 않는다.
typedef FoodDraft = ({
  String name,
  FoodKind kind,
  Map<Nutrient, NutrientAmount> nutrients,
});

/// 보호자가 등록한 사료. 새마다가 아니라 사용자마다 있다.
class RegisteredFood {
  const RegisteredFood({
    required this.id,
    required this.name,
    required this.kind,
    this.nutrients = const {},
  });

  factory RegisteredFood.fromJson(Map<String, dynamic> json) => RegisteredFood(
        id: json['id'] as String,
        name: json['name'] as String,
        kind: FoodKind.values.byName(json['kind'] as String),
        nutrients: nutrientsFromJson(
          json['nutrients'] as Map<String, dynamic>? ?? const {},
        ),
      );

  final String id;
  final String name;
  final FoodKind kind;
  final Map<Nutrient, NutrientAmount> nutrients;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'kind': kind.name,
        'nutrients': {
          for (final MapEntry(:key, :value) in nutrients.entries)
            key.name: value.toJson(),
        },
      };
}
