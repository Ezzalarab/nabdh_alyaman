import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nabdh_alyaman/core/error/failures.dart';
import 'package:nabdh_alyaman/data/models/claim_lookup_mapper.dart';
import 'package:nabdh_alyaman/domain/entities/auth_session.dart';
import 'package:nabdh_alyaman/domain/entities/claim.dart';
import 'package:nabdh_alyaman/presentation/blocs/claim/claim_bloc.dart';
import 'package:nabdh_alyaman/presentation/blocs/claim/claim_event.dart';
import 'package:nabdh_alyaman/presentation/blocs/claim/claim_state.dart';

import '../helpers/fake_auth_repo.dart';

const _prefill = ClaimPrefill(
  fullName: 'أحمد',
  bloodType: 'O+',
  gender: 'MALE',
  stateId: 1,
  districtId: 2,
);

const _lookup = ClaimLookup(
  claimable: true,
  verification: ClaimVerification.email,
  masked: 'a***@x.com',
  prefill: _prefill,
);

const _params = ClaimCompleteParams(
  identifier: '967771234567',
  code: '123456',
  password: 'secret12',
  fullName: 'أحمد',
  bloodType: 'O+',
  gender: 'MALE',
);

void main() {
  late FakeAuthRepo repo;
  setUp(() => repo = FakeAuthRepo());
  ClaimBloc build() => ClaimBloc(authRepo: repo);

  blocTest<ClaimBloc, ClaimState>(
    'lookup of a claimable record emits ClaimReady with the normalized id',
    build: build,
    setUp: () => repo.claimLookupResult = const Right(_lookup),
    act: (b) => b.add(ClaimLookupRequested('0771234567')),
    expect: () => [
      isA<ClaimLookingUp>(),
      ClaimReady(identifier: '967771234567', lookup: _lookup),
    ],
    verify: (_) => expect(repo.claimLookupCalls, ['967771234567']),
  );

  blocTest<ClaimBloc, ClaimState>(
    'claimable:false emits ClaimNotClaimable (not an error)',
    build: build,
    act: (b) => b.add(ClaimLookupRequested('771234567')),
    expect: () => [isA<ClaimLookingUp>(), ClaimNotClaimable('967771234567')],
  );

  blocTest<ClaimBloc, ClaimState>(
    'invalid identifier never reaches the server',
    build: build,
    act: (b) => b.add(ClaimLookupRequested('abc')),
    expect: () => [isA<ClaimMessage>(), isA<ClaimInitial>()],
    verify: (_) => expect(repo.claimLookupCalls, isEmpty),
  );

  blocTest<ClaimBloc, ClaimState>(
    'throttled lookup shows an Arabic message',
    build: build,
    setUp: () => repo.claimLookupResult = Left(ThrottledFailure()),
    act: (b) => b.add(ClaimLookupRequested('771234567')),
    expect: () => [
      isA<ClaimLookingUp>(),
      isA<ClaimMessage>().having(
        (m) => m.message,
        'message',
        'تجاوزت عدد المحاولات المسموح، حاول لاحقًا',
      ),
      isA<ClaimInitial>(),
    ],
  );

  blocTest<ClaimBloc, ClaimState>(
    'complete success emits ClaimSuccess with the session',
    build: build,
    setUp: () => repo.claimLookupResult = const Right(_lookup),
    act: (b) async {
      b.add(ClaimLookupRequested('771234567'));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      b.add(ClaimSubmitted(_params));
    },
    skip: 2,
    expect: () => [
      isA<ClaimSubmitting>(),
      ClaimSuccess(const AuthenticatedSession(userId: '9', role: 'DONOR')),
    ],
    verify: (_) => expect(repo.claimCompleteCalls.single, _params),
  );

  blocTest<ClaimBloc, ClaimState>(
    'ACCOUNT_CONFLICT shows the support message and returns to the form',
    build: build,
    setUp: () {
      repo.claimLookupResult = const Right(_lookup);
      repo.claimCompleteResult = Left(
        ConflictFailure(
          apiCode: 'ACCOUNT_CONFLICT',
          message: 'تعذّر إكمال الحساب، تواصل مع الدعم.',
        ),
      );
    },
    act: (b) async {
      b.add(ClaimLookupRequested('771234567'));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      b.add(ClaimSubmitted(_params));
    },
    skip: 2,
    expect: () => [
      isA<ClaimSubmitting>(),
      isA<ClaimMessage>().having(
        (m) => m.message,
        'message',
        contains('تواصل مع الدعم'),
      ),
      isA<ClaimReady>(),
    ],
  );

  blocTest<ClaimBloc, ClaimState>(
    'wrong code (400, English) falls back to Arabic and keeps the form',
    build: build,
    setUp: () {
      repo.claimLookupResult = const Right(_lookup);
      repo.claimCompleteResult = Left(
        ValidationFailure(message: 'Invalid code'),
      );
    },
    act: (b) async {
      b.add(ClaimLookupRequested('771234567'));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      b.add(ClaimSubmitted(_params));
    },
    skip: 2,
    expect: () => [
      isA<ClaimSubmitting>(),
      isA<ClaimMessage>().having(
        (m) => m.message,
        'message',
        'تأكد من صحة الرمز والبيانات المدخلة',
      ),
      isA<ClaimReady>(),
    ],
  );

  blocTest<ClaimBloc, ClaimState>(
    'resend asks the server again and confirms, keeping the form',
    build: build,
    setUp: () => repo.claimLookupResult = const Right(_lookup),
    act: (b) async {
      b.add(ClaimLookupRequested('771234567'));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      b.add(ClaimCodeResendRequested());
    },
    skip: 2,
    expect: () => [
      isA<ClaimMessage>().having((m) => m.isError, 'isError', false),
      isA<ClaimReady>(),
    ],
    verify: (_) => expect(repo.claimSendCodeCalls, ['967771234567']),
  );

  const startEmail = ClaimLookup(
    claimable: true,
    verification: ClaimVerification.email,
    masked: 'a***@x.com',
  );
  const verified = ClaimVerified(claimToken: 'tok', prefill: _prefill);

  blocTest<ClaimBloc, ClaimState>(
    'new server: start gives a code step with NO personal data, verify reveals it',
    build: build,
    setUp: () {
      repo.claimStartResult = const Right(startEmail);
      repo.claimVerifyResult = const Right(verified);
    },
    act: (b) async {
      b.add(ClaimLookupRequested('771234567'));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      b.add(ClaimCodeSubmitted('123456'));
    },
    expect: () => [
      isA<ClaimLookingUp>(),
      isA<ClaimCodeStep>().having(
        (s) => s.lookup.prefill,
        'prefill before verification',
        isNull,
      ),
      isA<ClaimLookingUp>(),
      isA<ClaimReady>()
          .having((s) => s.claimToken, 'token', 'tok')
          .having((s) => s.lookup.prefill, 'prefill', _prefill)
          .having((s) => s.codeInForm, 'codeInForm', false),
    ],
    verify: (_) {
      expect(repo.claimStartCalls, ['967771234567']);
      expect(repo.claimLookupCalls, isEmpty);
      expect(repo.claimVerifyCalls.single, ('967771234567', '123456'));
    },
  );

  blocTest<ClaimBloc, ClaimState>(
    'wrong code keeps the code step',
    build: build,
    setUp: () {
      repo.claimStartResult = const Right(startEmail);
      repo.claimVerifyResult = Left(ValidationFailure());
    },
    act: (b) async {
      b.add(ClaimLookupRequested('771234567'));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      b.add(ClaimCodeSubmitted('000000'));
    },
    skip: 3,
    expect: () => [isA<ClaimMessage>(), isA<ClaimCodeStep>()],
  );

  blocTest<ClaimBloc, ClaimState>(
    'record without a verification channel: blank form, no prefill, no code',
    build: build,
    setUp: () =>
        repo.claimStartResult = const Right(ClaimLookup(claimable: true)),
    act: (b) => b.add(ClaimLookupRequested('771234567')),
    expect: () => [
      isA<ClaimLookingUp>(),
      isA<ClaimReady>()
          .having((s) => s.lookup.prefill, 'prefill', isNull)
          .having((s) => s.codeInForm, 'codeInForm', false),
    ],
  );

  test('complete sends claimToken instead of code', () {
    const p = ClaimCompleteParams(
      identifier: '967771234567',
      code: '123456',
      claimToken: 'tok',
      password: 'secret12',
      fullName: 'أحمد',
      bloodType: 'O+',
      gender: 'MALE',
    );
    final j = p.toJson();
    expect(j['claimToken'], 'tok');
    expect(j.containsKey('code'), isFalse);
  });

  group('identify mappers', () {
    test('parses next and verification, rejects unknown shapes', () {
      expect(
        identifyResultFromJson({'next': 'claim', 'verification': 'phone'}),
        const IdentifyResult(
          next: IdentifyNext.claim,
          verification: ClaimVerification.phone,
        ),
      );
      expect(
        identifyResultFromJson({'next': 'register'})!.next,
        IdentifyNext.register,
      );
      expect(identifyResultFromJson({'next': 'x'}), isNull);
      expect(identifyResultFromJson('oops'), isNull);
    });

    test('start has no prefill; verify needs token and prefill', () {
      final s = claimStartFromJson({
        'claimable': true,
        'verification': 'email',
        'masked': 'a***@x.com',
        'prefill': {'fullName': 'leak'},
      });
      expect(s.prefill, isNull);
      final open = claimStartFromJson({
        'claimable': true,
        'verification': 'none',
        'prefill': {'fullName': 'أحمد', 'bloodType': 'O+', 'gender': 'MALE'},
      });
      expect(open.prefill?.fullName, 'أحمد');
      expect(claimVerifiedFromJson({'claimToken': 't'}), isNull);
      expect(
        claimVerifiedFromJson({
          'claimToken': 't',
          'prefill': {'fullName': 'أ', 'bloodType': 'O+', 'gender': 'MALE'},
        })!.claimToken,
        't',
      );
    });
  });

  group('claimLookupFromJson', () {
    test('parses a full claimable reply', () {
      final l = claimLookupFromJson({
        'claimable': true,
        'verification': 'email',
        'masked': 'a***@x.com',
        'maskedEmail': 'a***@x.com',
        'prefill': {
          'fullName': 'أحمد',
          'bloodType': 'O+',
          'gender': 'MALE',
          'birthDate': '1990-05-01T00:00:00.000Z',
          'locationId': 5,
          'stateId': 1,
          'districtId': 5,
          'localityText': null,
          'lastDonationAt': null,
        },
      });
      expect(l.claimable, isTrue);
      expect(l.verification, ClaimVerification.email);
      expect(l.masked, 'a***@x.com');
      expect(l.prefill!.districtId, 5);
      expect(l.prefill!.birthDate!.year, 1990);
      expect(l.prefill!.localityText, isNull);
      expect(l.needsCode, isTrue);
    });

    test('verification none and phone', () {
      Map<String, dynamic> body(String v) => {
        'claimable': true,
        'verification': v,
        'prefill': {'fullName': 'a', 'bloodType': 'O+', 'gender': 'MALE'},
      };
      expect(claimLookupFromJson(body('none')).needsCode, isFalse);
      expect(
        claimLookupFromJson(body('phone')).verification,
        ClaimVerification.phone,
      );
    });

    test('{claimable:false} and garbage are not claimable (no crash)', () {
      expect(claimLookupFromJson({'claimable': false}).claimable, isFalse);
      expect(claimLookupFromJson(null).claimable, isFalse);
      expect(claimLookupFromJson('x').claimable, isFalse);
      expect(claimLookupFromJson({'claimable': true}).claimable, isFalse);
    });
  });

  test('ClaimCompleteParams.toJson omits empty optionals', () {
    final json = const ClaimCompleteParams(
      identifier: '967771234567',
      password: 'secret12',
      fullName: ' أحمد ',
      bloodType: 'O+',
      gender: 'MALE',
      email: ' ',
      localityText: '',
      stateId: 1,
      districtId: 2,
      locationId: 2,
    ).toJson();
    expect(json.keys.toSet(), {
      'identifier',
      'password',
      'fullName',
      'bloodType',
      'gender',
      'stateId',
      'districtId',
      'locationId',
    });
    expect(json['fullName'], 'أحمد');
  });
}
