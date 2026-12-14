import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';
import '../entities/blood_center.dart';
import '../entities/donor.dart';

abstract class SearchRepo {
  Future<Either<Failure, List<Donor>>> searchDonors({
    required String bloodType,
    required int stateId,
    List<int> districtIds = const [],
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
