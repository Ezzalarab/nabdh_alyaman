import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nabdh_alyaman/core/error/failures.dart';
import 'package:nabdh_alyaman/domain/entities/blood_center.dart';
import 'package:nabdh_alyaman/domain/entities/donor.dart';
import 'package:nabdh_alyaman/domain/entities/donors_page.dart';
import 'package:nabdh_alyaman/domain/repositories/search_repo.dart';
import 'package:nabdh_alyaman/domain/usecases/search_centers_uc.dart';
import 'package:nabdh_alyaman/domain/usecases/search_donors_uc.dart';
import 'package:nabdh_alyaman/presentation/blocs/search/search_bloc.dart';

class FakeSearchRepo implements SearchRepo {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  Either<Failure, DonorsPage>? donorsResult;
  final cursors = <int?>[];
  Either<Failure, List<BloodCenter>>? centersResult;

  @override
  Future<Either<Failure, DonorsPage>> searchDonors({
    required String bloodType,
    required int stateId,
    List<int> districtIds = const [],
    int? cursor,
  }) async {
    cursors.add(cursor);
    return donorsResult ?? const Right(DonorsPage(donors: []));
  }

  Either<Failure, bool>? reportResult;

  @override
  Future<Either<Failure, bool>> reportDonor({
    required String donorId,
    required String reason,
    String? details,
  }) async => reportResult ?? const Right(false);

  @override
  Future<Either<Failure, List<BloodCenter>>> searchCenters({
    required int stateId,
    List<int> districtIds = const [],
  }) async => centersResult ?? const Right([]);
}

void main() {
  late FakeSearchRepo repo;
  late SearchBloc bloc;

  final donor = Donor(
    id: '1',
    email: '',
    name: 'D',
    phone: '967771234567',
    bloodType: 'O+',
    state: '1',
    district: '1',
    neighborhood: '',
    lat: '15',
    lon: '44',
    brithDate: '',
    image: '',
    isShown: '1',
    isShownPhone: '1',
    isGpsOn: '1',
    token: '',
  );

  final center = BloodCenter(
    name: 'Center',
    email: '',
    password: '',
    phone: '967771111111',
    state: '1',
    district: '1',
    neighborhood: '',
    image: '',
    lastUpdate: '',
    lat: '15',
    lon: '44',
    token: '',
    status: 'active',
    aPlus: 0,
    aMinus: 0,
    bPlus: 0,
    bMinus: 0,
    abPlus: 0,
    abMinus: 0,
    oPlus: 1,
    oMinus: 0,
  );

  setUp(() {
    repo = FakeSearchRepo();
    bloc = SearchBloc(
      searchDonorsUC: SearchDonorsUC(searchRepository: repo),
      searchCentersUC: SearchCentersUC(searchRepository: repo),
    );
  });

  tearDown(() => bloc.close());

  blocTest<SearchBloc, SearchState>(
    'SearchRequested without filters emits failure',
    build: () => bloc,
    act: (b) => b.add(const SearchRequested()),
    expect: () => [isA<SearchFailure>()],
  );

  blocTest<SearchBloc, SearchState>(
    'SearchRequested emits success with donors and centers',
    build: () => bloc,
    setUp: () {
      repo.donorsResult = Right(DonorsPage(donors: [donor]));
      repo.centersResult = Right([center]);
    },
    act: (b) => b.add(
      const SearchRequested(bloodType: 'O+', stateId: 1, districtIds: [1]),
    ),
    expect: () => [isA<SearchLoading>(), isA<SearchSuccess>()],
  );

  Donor donorWith(String id) => Donor(
    id: id,
    email: '',
    name: 'D$id',
    phone: '',
    bloodType: 'O+',
    state: '1',
    district: '1',
    neighborhood: '',
    lat: '15',
    lon: '44',
    brithDate: '',
    image: '',
    isShown: '1',
    isShownPhone: '1',
    isGpsOn: '1',
    token: '',
  );

  blocTest<SearchBloc, SearchState>(
    'nearby donors are kept apart and also go to the map',
    build: () => bloc,
    setUp: () {
      repo.donorsResult = Right(
        DonorsPage(donors: [donor], nearby: [donorWith('9')]),
      );
    },
    act: (b) => b.add(
      const SearchRequested(bloodType: 'O+', stateId: 1, districtIds: [1]),
    ),
    skip: 1,
    expect: () => [
      isA<SearchSuccess>()
          .having((s) => s.donors.length, 'donors', 1)
          .having((s) => s.nearby.length, 'nearby', 1)
          .having((s) => s.stateDonors.length, 'map donors', 2),
    ],
  );

  blocTest<SearchBloc, SearchState>(
    'the next page is appended, and the last page ends the loading',
    build: () => bloc,
    act: (b) async {
      repo.donorsResult = Right(DonorsPage(donors: [donor], nextCursor: 7));
      b.add(
        const SearchRequested(bloodType: 'O+', stateId: 1, districtIds: [1]),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));
      repo.donorsResult = Right(DonorsPage(donors: [donorWith('2')]));
      b.add(const SearchLoadMoreRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));
      b.add(const SearchLoadMoreRequested());
    },
    skip: 2,
    verify: (b) {
      final s = b.state as SearchSuccess;
      expect(s.donors.map((d) => d.id), ['1', '2']);
      expect(s.nextCursor, isNull);
      expect(s.loadingMore, isFalse);
      // The third request found no cursor and asked for nothing.
      expect(repo.cursors, [null, 7]);
    },
  );

  blocTest<SearchBloc, SearchState>(
    'a failed next page keeps what is shown',
    build: () => bloc,
    act: (b) async {
      repo.donorsResult = Right(DonorsPage(donors: [donor], nextCursor: 7));
      b.add(
        const SearchRequested(bloodType: 'O+', stateId: 1, districtIds: [1]),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));
      repo.donorsResult = Left(OffLineFailure());
      b.add(const SearchLoadMoreRequested());
    },
    skip: 2,
    verify: (b) {
      final s = b.state as SearchSuccess;
      expect(s.donors.length, 1);
      expect(s.nextCursor, 7);
      expect(s.loadingMore, isFalse);
    },
  );

  test(
    'every search tells the chosen area: one district, else the governorate',
    () async {
      final areas = <int>[];
      final b = SearchBloc(
        searchDonorsUC: SearchDonorsUC(searchRepository: repo),
        searchCentersUC: SearchCentersUC(searchRepository: repo),
        onAreaChosen: areas.add,
      );
      b.add(
        const SearchRequested(
          bloodType: 'O+',
          stateId: 101,
          districtIds: [1013],
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));
      b.add(
        const SearchRequested(
          bloodType: 'O+',
          stateId: 101,
          districtIds: [1013, 1014],
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(areas, [1013, 101]);
      await b.close();
    },
  );

  blocTest<SearchBloc, SearchState>(
    'changing filters drops old results and clears the district (A11)',
    build: () => bloc,
    act: (b) async {
      b.add(
        const SearchRequested(bloodType: 'O+', stateId: 1, districtIds: [1]),
      );
      await Future<void>.delayed(Duration.zero);
      b.add(const SearchFiltersChanged(bloodType: 'O+', stateId: 2));
    },
    skip: 2,
    expect: () => [
      isA<SearchInitial>()
          .having((s) => s.stateId, 'stateId', 2)
          .having((s) => s.districtIds, 'districtIds', isEmpty),
    ],
  );

  blocTest<SearchBloc, SearchState>(
    'a reply for replaced filters is ignored (A11)',
    build: () => bloc,
    act: (b) => b
      ..add(
        const SearchRequested(bloodType: 'O+', stateId: 1, districtIds: [1]),
      )
      ..add(const SearchFiltersChanged(bloodType: 'A+', stateId: 1)),
    wait: const Duration(milliseconds: 20),
    expect: () => [isA<SearchLoading>(), isA<SearchInitial>()],
  );

  blocTest<SearchBloc, SearchState>(
    'SearchTabChanged updates tab on success state',
    build: () => bloc,
    seed: () => SearchSuccess(
      donors: [donor],
      centers: [center],
      stateDonors: [donor],
      selectedTabIndex: 0,
      bloodType: 'O+',
      stateId: 1,
      districtIds: [1],
    ),
    act: (b) => b.add(const SearchTabChanged(1)),
    expect: () => [predicate<SearchSuccess>((s) => s.selectedTabIndex == 1)],
  );
}
