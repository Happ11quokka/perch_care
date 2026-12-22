import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/visit_summary.dart';
import '../../providers/locale_provider.dart';
import '../../providers/repository_providers.dart';
import '../../providers/today_provider.dart';
import '../../repositories/report_share_repository.dart';

typedef VisitSummaryState = ({VisitSummary summary, int unsent});

/// 새 한 마리의 병원 방문 요약. 열 때마다 서버에서 새로 받는다.
class VisitSummaryViewModel
    extends AutoDisposeFamilyAsyncNotifier<VisitSummaryState, String> {
  ReportShareRepository get _repo => ref.read(reportShareRepositoryProvider);

  @override
  Future<VisitSummaryState> build(String arg) async {
    ref.watch(localeNotifierProvider); // 글을 서버가 앱 언어로 만든다
    final today = ref.watch(todayProvider);
    final summary = await _repo.fetchVetSummary(petId: arg, until: today);
    return (summary: summary, unsent: _repo.unsentCount(arg));
  }

  /// 지금 보이는 요약과 같은 기간의 링크를 만든다.
  Future<String> createLink() async => _repo.shareVetSummary(
        petId: arg,
        until: (await future).summary.end,
      );
}

final visitSummaryViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<VisitSummaryViewModel, VisitSummaryState, String>(
  VisitSummaryViewModel.new,
);
