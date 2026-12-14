import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';
import '../repositories/search_repo.dart';

/// أسباب البلاغ عن متبرع كما يقبلها الخادم (`POST /donors/:id/report`).
const donorReportReasons = <String, String>{
  'SPAM': 'رسائل أو اتصالات مزعجة',
  'FAKE': 'حساب وهمي',
  'ABUSIVE': 'سلوك مسيء',
  'WRONG_NUMBER': 'رقم الهاتف خاطئ',
  'WRONG_BLOOD_TYPE': 'فصيلة الدم غير صحيحة',
  'PRICE_SELLING': 'يطلب مقابلًا ماديًا',
  'OTHER': 'سبب آخر',
};

class ReportDonorUC {
  ReportDonorUC({required SearchRepo searchRepository})
      : _repository = searchRepository;

  final SearchRepo _repository;

  /// `Right(true)` إن كان المستخدم قد أبلغ عن هذا المتبرع سابقًا.
  Future<Either<Failure, bool>> call({
    required String donorId,
    required String reason,
    String? details,
  }) =>
      _repository.reportDonor(
        donorId: donorId,
        reason: reason,
        details: details,
      );
}
