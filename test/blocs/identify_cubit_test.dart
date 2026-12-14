import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nabdh_alyaman/core/error/failures.dart';
import 'package:nabdh_alyaman/domain/entities/claim.dart';
import 'package:nabdh_alyaman/presentation/blocs/identify/identify_cubit.dart';

import '../helpers/fake_auth_repo.dart';

void main() {
  late FakeAuthRepo repo;
  setUp(() => repo = FakeAuthRepo());

  blocTest<IdentifyCubit, IdentifyState>(
    'normalizes the phone and reports the server decision',
    build: () => IdentifyCubit(authRepo: repo),
    setUp: () => repo.identifyResult = const Right(
      IdentifyResult(
        next: IdentifyNext.claim,
        verification: ClaimVerification.email,
      ),
    ),
    act: (c) => c.identify('0771234567'),
    expect: () => [
      isA<IdentifyLoading>(),
      const IdentifyDone(
        '967771234567',
        IdentifyResult(
          next: IdentifyNext.claim,
          verification: ClaimVerification.email,
        ),
      ),
    ],
    verify: (_) => expect(repo.identifyCalls, ['967771234567']),
  );

  blocTest<IdentifyCubit, IdentifyState>(
    'invalid input never reaches the server',
    build: () => IdentifyCubit(authRepo: repo),
    act: (c) => c.identify('abc'),
    expect: () => [isA<IdentifyFailed>()],
    verify: (_) => expect(repo.identifyCalls, isEmpty),
  );

  blocTest<IdentifyCubit, IdentifyState>(
    '404 means an old server: legacy flag set',
    build: () => IdentifyCubit(authRepo: repo),
    setUp: () => repo.identifyResult = Left(NotFoundFailure()),
    act: (c) => c.identify('771234567'),
    expect: () => [
      isA<IdentifyLoading>(),
      isA<IdentifyFailed>().having((f) => f.legacyServer, 'legacy', true),
    ],
  );

  blocTest<IdentifyCubit, IdentifyState>(
    'throttling is a real failure, not legacy',
    build: () => IdentifyCubit(authRepo: repo),
    setUp: () => repo.identifyResult = Left(ThrottledFailure()),
    act: (c) => c.identify('771234567'),
    expect: () => [
      isA<IdentifyLoading>(),
      isA<IdentifyFailed>().having((f) => f.legacyServer, 'legacy', false),
    ],
  );
}
