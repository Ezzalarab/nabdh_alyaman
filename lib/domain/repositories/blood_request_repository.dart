import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';
import '../entities/blood_request.dart';

abstract class BloodRequestRepository {
  Future<Either<Failure, BloodRequest>> create(BloodRequestCreateParams params);

  Future<Either<Failure, BloodRequestPageResult>> loadList({
    String? bloodType,
    int? stateId,
    String? cursor,
    int? limit,
  });

  /// طلبات المستخدم نفسه بكل حالاتها، الأحدث أولاً.
  Future<Either<Failure, List<BloodRequest>>> loadMine();

  Future<Either<Failure, BloodRequest>> loadDetail(String id);

  Future<Either<Failure, BloodRequest>> updateStatus({
    required String id,
    required String status,
  });

  /// بلاغ عن طلب غير لائق. `Right(true)` إن كان قد أُبلغ عنه سابقًا من نفس المستخدم.
  Future<Either<Failure, bool>> report({
    required String id,
    required String reason,
    String? details,
  });

  /// رقم طالب الدم، لمن وصله الطلب فقط وحين سمح الطالب. غير ذلك `Left`.
  Future<Either<Failure, String>> contactPhone(String id);
}
