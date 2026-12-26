import 'pet_birth.dart';

/// 반려동물 모델
class Pet {
  final String id;
  final String userId;
  final String name;
  final String species; // 'dog', 'cat', 'bird', 'hamster' 등
  final String? breed;
  final String? breedId; // breed_standards 테이블 FK
  final String? breedKey; // 언어와 관계없는 품종 이름. 종별 그림을 고른다. 기기에 저장된 새에는 없다
  final DateTime? birthDate; // 날짜나 연·월을 알 때만 있다. 화면에는 birth를 쓴다
  final PetBirth? birth; // 생일을 어디까지 아는지와 태어났을 수 있는 기간
  final String? gender; // 'male', 'female', 'unknown'
  final String? growthStage; // 'rapid_growth', 'post_growth', 'adult' (새 전용). 보호자가 고른 값
  final String? currentGrowthStage; // 서버가 오늘 나이로 계산한 단계. 값은 growthStage와 같다
  final double? weight; // 체중 (g 단위)
  final DateTime? adoptionDate; // 가족이 된 날
  final String? profileImageUrl;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Pet({
    required this.id,
    required this.userId,
    required this.name,
    required this.species,
    this.breed,
    this.breedId,
    this.breedKey,
    this.birthDate,
    this.birth,
    this.gender,
    this.growthStage,
    this.currentGrowthStage,
    this.weight,
    this.adoptionDate,
    this.profileImageUrl,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Pet.fromJson(Map<String, dynamic> json) {
    return Pet(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      name: json['name'] as String,
      species: json['species'] as String,
      breed: json['breed'] as String?,
      breedId: json['breed_id'] as String?,
      breedKey: json['breed_key'] as String?,
      birthDate: json['birth_date'] != null
          ? DateTime.parse(json['birth_date'] as String)
          : null,
      birth: PetBirth.fromPetJson(json),
      gender: json['gender'] as String?,
      growthStage: json['growth_stage'] as String?,
      currentGrowthStage: json['current_growth_stage'] as String?,
      weight: (json['weight'] as num?)?.toDouble(),
      adoptionDate: json['adoption_date'] != null
          ? DateTime.parse(json['adoption_date'] as String)
          : null,
      profileImageUrl: json['profile_image_url'] as String?,
      isActive: json['is_active'] as bool? ?? true,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'name': name,
      'species': species,
      'breed': breed,
      if (breedId != null) 'breed_id': breedId,
      'birth_date': birthDate?.toIso8601String().split('T').first,
      if (birth != null) ...birth!.toJson(),
      'gender': gender,
      'growth_stage': growthStage,
      if (weight != null) 'weight': weight,
      'adoption_date': adoptionDate?.toIso8601String().split('T').first,
      'profile_image_url': profileImageUrl,
      'is_active': isActive,
    };
  }

  /// Insert용 JSON (id, timestamps 제외)
  Map<String, dynamic> toInsertJson() {
    return {
      'user_id': userId,
      'name': name,
      'species': species,
      if (breed != null) 'breed': breed,
      if (breedId != null) 'breed_id': breedId,
      if (birthDate != null)
        'birth_date': birthDate!.toIso8601String().split('T').first,
      if (gender != null) 'gender': gender,
      if (growthStage != null) 'growth_stage': growthStage,
      if (weight != null) 'weight': weight,
      if (adoptionDate != null)
        'adoption_date': adoptionDate!.toIso8601String().split('T').first,
      if (profileImageUrl != null) 'profile_image_url': profileImageUrl,
      'is_active': isActive,
    };
  }

  Pet copyWith({
    String? id,
    String? userId,
    String? name,
    String? species,
    String? breed,
    String? breedId,
    String? breedKey,
    DateTime? birthDate,
    PetBirth? birth,
    String? gender,
    String? growthStage,
    String? currentGrowthStage,
    double? weight,
    DateTime? adoptionDate,
    String? profileImageUrl,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Pet(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      species: species ?? this.species,
      breed: breed ?? this.breed,
      breedId: breedId ?? this.breedId,
      breedKey: breedKey ?? this.breedKey,
      birthDate: birthDate ?? this.birthDate,
      birth: birth ?? this.birth,
      gender: gender ?? this.gender,
      growthStage: growthStage ?? this.growthStage,
      currentGrowthStage: currentGrowthStage ?? this.currentGrowthStage,
      weight: weight ?? this.weight,
      adoptionDate: adoptionDate ?? this.adoptionDate,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Pet && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
