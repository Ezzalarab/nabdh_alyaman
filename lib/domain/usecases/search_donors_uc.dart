import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';
import '../entities/donors_page.dart';
import '../repositories/search_repo.dart';

class SearchDonorsUC {
  SearchDonorsUC({required this.searchRepository});

  final SearchRepo searchRepository;

  Future<Either<Failure, DonorsPage>> call({
    required String bloodType,
    required int stateId,
    List<int> districtIds = const [],
    int? cursor,
  }) {
    return searchRepository.searchDonors(
      bloodType: bloodType,
      stateId: stateId,
      districtIds: districtIds,
      cursor: cursor,
    );
  }
}
