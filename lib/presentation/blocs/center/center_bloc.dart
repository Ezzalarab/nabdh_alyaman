import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';
import '../../../data/models/center_profile_dto.dart';
import '../../../domain/entities/blood_center.dart';
import '../../../domain/models/center_profile_form.dart';
import '../../../domain/usecases/center/center_use_case.dart';

part 'center_event.dart';
part 'center_state.dart';

class CenterBloc extends Bloc<CenterEvent, CenterState> {
  CenterBloc({required CenterUseCase centerUseCase})
    : _centerUseCase = centerUseCase,
      super(CenterInitial()) {
    on<CenterProfileLoadRequested>(_onLoad);
    on<CenterProfileUpdateSubmitted>(_onProfileUpdate);
    on<CenterStockSaveSubmitted>(_onStockSave);
    on<CenterDonationRecordSubmitted>(_onDonation);
    on<CenterStockHistoryLoadRequested>(_onHistory);
    on<CenterResetRequested>(_onReset);
  }

  final CenterUseCase _centerUseCase;

  /// Bumped on reset so that late replies for the previous account are dropped.
  int _session = 0;

  /// A stock save failed and the server stock could not be read back, so the
  /// baseline on screen may be wrong.
  bool _stockBaselineStale = false;

  void _onReset(CenterResetRequested event, Emitter<CenterState> emit) {
    _session++;
    _stockBaselineStale = false;
    emit(CenterInitial());
  }

  Map<String, int> _baselineFromCenter(BloodCenter center) {
    return ProfileCenterData.fromBloodCenter(center).stockSnapshot();
  }

  Future<void> _onLoad(
    CenterProfileLoadRequested event,
    Emitter<CenterState> emit,
  ) async {
    final session = _session;
    emit(CenterLoadingBeforeFetch());
    final result = await _centerUseCase.loadProfile();
    if (session != _session) return;
    result.fold(
      (failure) => emit(CenterFailure(message: getFailureMessage(failure))),
      (center) {
        _stockBaselineStale = false;
        emit(
          CenterProfileLoaded(
            center: center,
            stockBaseline: _baselineFromCenter(center),
          ),
        );
      },
    );
  }

  Future<void> _onProfileUpdate(
    CenterProfileUpdateSubmitted event,
    Emitter<CenterState> emit,
  ) async {
    final session = _session;
    emit(CenterLoading());
    final result = await _centerUseCase.updateProfile(data: event.data);
    if (session != _session) return;
    await result.fold(
      (failure) async {
        emit(CenterFailure(message: getFailureMessage(failure)));
      },
      (center) async {
        _stockBaselineStale = false;
        emit(CenterSuccess(message: 'تم حفظ بيانات المركز'));
        emit(
          CenterProfileLoaded(
            center: center,
            stockBaseline: _baselineFromCenter(center),
          ),
        );
      },
    );
  }

  Future<void> _onStockSave(
    CenterStockSaveSubmitted event,
    Emitter<CenterState> emit,
  ) async {
    final session = _session;
    emit(CenterLoading());
    var current = event.current;
    var baseline = event.baseline;

    if (_stockBaselineStale) {
      final reloaded = await _centerUseCase.loadProfile();
      if (session != _session) return;
      final failed = reloaded.fold(
        (failure) {
          emit(CenterFailure(message: getFailureMessage(failure)));
          return true;
        },
        (center) {
          current = current.rebasedOn(center, baseline);
          baseline = _baselineFromCenter(center);
          _stockBaselineStale = false;
          return false;
        },
      );
      if (failed) return;
    }

    final result = await _centerUseCase.applyStockDeltas(
      current: current,
      baseline: baseline,
      reason: event.reason,
    );
    if (session != _session) return;

    await result.fold(
      (failure) async {
        // Some blood types may already be saved: read the stock back before
        // the user can press save again.
        final reloaded = await _centerUseCase.loadProfile();
        if (session != _session) return;
        final message = getFailureMessage(failure);
        reloaded.fold(
          (_) {
            _stockBaselineStale = true;
            emit(CenterFailure(message: message));
          },
          (center) {
            emit(
              CenterFailure(
                message: '$message\nراجع الأرقام ثم اضغط حفظ لإكمال المتبقي',
              ),
            );
            emit(
              CenterProfileLoaded(
                center: center,
                stockBaseline: _baselineFromCenter(center),
                pendingStock: current.rebasedOn(center, baseline),
              ),
            );
          },
        );
      },
      (_) async {
        add(CenterProfileLoadRequested());
        emit(CenterSuccess(message: 'تم تحديث المخزون'));
      },
    );
  }

  Future<void> _onDonation(
    CenterDonationRecordSubmitted event,
    Emitter<CenterState> emit,
  ) async {
    final session = _session;
    emit(CenterLoading());
    final result = await _centerUseCase.recordDonation(
      donorId: event.donorId,
      notes: event.notes,
    );
    if (session != _session) return;
    result.fold(
      (failure) => emit(CenterFailure(message: getFailureMessage(failure))),
      (donation) {
        final parts = <String>['تم تسجيل التبرع'];
        if (donation.eligibleUntil != null &&
            donation.eligibleUntil!.isNotEmpty) {
          parts.add('أهلية المتبرع حتى: ${donation.eligibleUntil}');
        }
        emit(CenterSuccess(message: parts.join('\n')));
      },
    );
  }

  Future<void> _onHistory(
    CenterStockHistoryLoadRequested event,
    Emitter<CenterState> emit,
  ) async {
    final session = _session;
    if (!event.append) {
      emit(CenterLoading());
    }
    final result = await _centerUseCase.loadStockHistory(cursor: event.cursor);
    if (session != _session) return;
    result.fold(
      (failure) {
        final previous = state;
        emit(CenterFailure(message: getFailureMessage(failure)));
        // A failed "load more" must not wipe the entries already shown.
        if (event.append && previous is CenterStockHistoryLoaded) {
          emit(previous);
        }
      },
      (page) {
        final previous = state;
        var items = page.items;
        if (event.append && previous is CenterStockHistoryLoaded) {
          items = [...previous.items, ...page.items];
        }
        emit(
          CenterStockHistoryLoaded(
            items: items,
            nextCursor: page.nextCursor,
            hasNextPage: page.hasNextPage,
            append: event.append,
          ),
        );
      },
    );
  }
}
