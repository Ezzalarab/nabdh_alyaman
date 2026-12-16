import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nabdh_alyaman/core/error/failures.dart';
import 'package:nabdh_alyaman/core/network/api_exception_mapper.dart';

DioException _err(int status, [Object? body]) {
  final o = RequestOptions(path: '/x');
  return DioException(
    requestOptions: o,
    type: DioExceptionType.badResponse,
    response: Response<dynamic>(
      requestOptions: o,
      statusCode: status,
      data: body,
    ),
  );
}

void main() {
  test('404 maps to NotFoundFailure with an Arabic default (A14)', () {
    final f = mapDioExceptionToFailure(
      _err(404, {'message': 'Donor not found'}),
    );
    expect(f, isA<NotFoundFailure>());
    expect(getFailureMessage(f), 'البيانات المطلوبة غير موجودة أو تم حذفها');
  });

  test('409 maps to ConflictFailure and keeps an Arabic server message', () {
    final f = mapDioExceptionToFailure(_err(409, {'message': 'الرقم مسجّل'}));
    expect(f, isA<ConflictFailure>());
    expect(getFailureMessage(f), 'الرقم مسجّل');
  });

  test('422 maps to ValidationFailure', () {
    expect(mapDioExceptionToFailure(_err(422)), isA<ValidationFailure>());
  });

  test('other 4xx maps to ApiFailure with its status', () {
    final f = mapDioExceptionToFailure(_err(418));
    expect(f, isA<ApiFailure>().having((a) => a.statusCode, 'status', 418));
  });

  test('5xx is still ServerFailure', () {
    expect(mapDioExceptionToFailure(_err(502)), isA<ServerFailure>());
  });

  test('403 ACCOUNT_CLAIMABLE keeps code and claim hint', () {
    final f = mapDioExceptionToFailure(
      _err(403, {
        'message': 'لدينا بياناتك كمتبرع.',
        'code': 'ACCOUNT_CLAIMABLE',
        'claim': 'register',
      }),
    );
    expect(
      f,
      isA<ForbiddenFailure>()
          .having((x) => x.isAccountClaimable, 'claimable', true)
          .having((x) => x.claim, 'claim', 'register'),
    );
  });

  test('409 ACCOUNT_CLAIMABLE / ACCOUNT_CONFLICT keep their code', () {
    final a = mapDioExceptionToFailure(
      _err(409, {
        'message': 'm',
        'code': 'ACCOUNT_CLAIMABLE',
        'claim': 'forgot_password',
      }),
    );
    expect(
      a,
      isA<ConflictFailure>()
          .having((x) => x.isAccountClaimable, 'claimable', true)
          .having((x) => x.claim, 'claim', 'forgot_password'),
    );
    final b = mapDioExceptionToFailure(_err(409, {'code': 'ACCOUNT_CONFLICT'}));
    expect(
      b,
      isA<ConflictFailure>().having(
        (x) => x.apiCode,
        'code',
        'ACCOUNT_CONFLICT',
      ),
    );
  });
}
