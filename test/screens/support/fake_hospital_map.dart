import 'package:flutter/material.dart';

import 'package:perch_care/src/models/hospital.dart';
import 'package:perch_care/src/repositories/map_repository.dart';
import 'package:perch_care/src/view_models/hospital/hospital_search_view_model.dart';

/// 네이버 지도 대신 핀 이름만 늘어놓는다. [FakeMaps]와 함께 쓴다.
class FakeHospitalMap extends StatelessWidget {
  const FakeHospitalMap({
    super.key,
    required this.pins,
    required this.selectedId,
    required this.here,
    required this.area,
    required this.areaKey,
    required this.onSelected,
    required this.onLoaded,
  });

  final List<HospitalPin> pins;
  final String? selectedId;
  final GeoPoint? here;
  final GeoBounds area;
  final Object areaKey;
  final ValueChanged<String?> onSelected;
  final VoidCallback onLoaded;

  @override
  Widget build(BuildContext context) => ListView(
        children: [
          GestureDetector(
            onTap: () => onSelected(null),
            child: const SizedBox(height: 44, child: Text('빈 곳')),
          ),
          for (final pin in pins)
            GestureDetector(
              onTap: () => onSelected(pin.id),
              child: SizedBox(height: 44, child: Text('핀 ${pin.id}')),
            ),
        ],
      );
}

class FakeMaps implements MapRepository {
  int starts = 0;
  bool available = true;
  late VoidCallback refuse;

  @override
  Future<void> start({required VoidCallback onRefused}) async {
    starts++;
    refuse = onRefused;
    if (!available) throw const MapUnavailableException();
  }
}
