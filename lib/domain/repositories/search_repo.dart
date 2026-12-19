import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';
import '../entities/blood_center.dart';
import '../entities/donor_point.dart';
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

  /// The same search as [searchDonors], all pages at once, without phones.
  Future<Either<Failure, MapDonors>> mapDonors({
    required String bloodType,
    required int stateId,
    List<int> districtIds = const [],
  });

  /// One donor's phone, asked for when the user wants to call. Null if hidden
  /// (hidden by the donor, or the daily limit was reached).
  Future<Either<Failure, List<String>>> donorPhones(String donorId);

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
