import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';
import '../entities/blood_center.dart';
import '../entities/donors_page.dart';

abstract class SearchRepo {
  /// [cursor] asks for the next page; the first page also carries donors
  /// from nearby areas when the chosen one has too few.
  Future<Either<Failure, DonorsPage>> searchDonors({
    required String bloodType,
    required int stateId,
    List<int> districtIds = const [],
    int? cursor,
  });

  Future<Either<Failure, List<BloodCenter>>> searchCenters({
    required int stateId,
    List<int> districtIds = const [],
  });

  /// بلاغ عن متبرع. `Right(true)` إن كان المستخدم قد أبلغ عنه سابقًا.
  Future<Either<Failure, bool>> reportDonor({
    required String donorId,
    required String reason,
    String? details,
  });
}
