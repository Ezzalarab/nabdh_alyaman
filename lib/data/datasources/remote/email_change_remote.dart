import 'package:dio/dio.dart';

import '../../../core/error/failures.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception_mapper.dart';

/// A request to change the email of an account, as the owner sees it.
class PendingEmailChange {
  const PendingEmailChange({
    required this.id,
    required this.newEmailMasked,
    this.reviewAfter,
  });

  final String id;
  final String newEmailMasked;
  final DateTime? reviewAfter;

  static PendingEmailChange? fromJson(dynamic raw) {
    if (raw is! Map) return null;
    final id = raw['id']?.toString() ?? '';
    if (id.isEmpty) return null;
    return PendingEmailChange(
      id: id,
      newEmailMasked: raw['newEmailMasked']?.toString() ?? '',
      reviewAfter: DateTime.tryParse(
        raw['reviewAfter']?.toString() ?? '',
      )?.toLocal(),
    );
  }
}

/// `auth/email-change/*`: the email never changes directly; a request waits
/// for the owner's rejection window and a moderator.
class EmailChangeRemote {
  EmailChangeRemote(this._api);
  final ApiClient _api;

  /// Anonymous request; the server always answers 200 (no account leak).
  Future<void> request({required String phone, required String email}) async {
    try {
      await _api.post<dynamic>(
        '/auth/email-change/request',
        data: {'phone': phone, 'email': email},
      );
    } on DioException catch (e) {
      throw mapDioExceptionToFailure(e);
    }
  }

  Future<List<PendingEmailChange>> pending() async {
    try {
      final res = await _api.get<dynamic>('/auth/email-change/pending');
      final data = res.data;
      if (data is! List) return const [];
      return data.map(PendingEmailChange.fromJson).nonNulls.toList();
    } on DioException catch (e) {
      throw mapDioExceptionToFailure(e);
    }
  }

  Future<void> reject(String id) async {
    try {
      await _api.post<dynamic>('/auth/email-change/$id/reject');
    } on DioException catch (e) {
      throw mapDioExceptionToFailure(e);
    }
  }
}

String emailChangeFailureText(Object e) =>
    e is Failure ? getFailureMessage(e) : 'تعذّر إتمام الطلب، حاول لاحقًا';
