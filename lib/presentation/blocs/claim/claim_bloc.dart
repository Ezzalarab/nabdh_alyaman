import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/auth/auth_identifier.dart';
import '../../../core/error/failures.dart';
import '../../../domain/repositories/auth_repo.dart';
import 'claim_event.dart';
import 'claim_state.dart';

/// Claim flow for imported donors: lookup → review/edit → complete.
class ClaimBloc extends Bloc<ClaimEvent, ClaimState> {
  ClaimBloc({required AuthRepo authRepo})
      : _authRepo = authRepo,
        super(ClaimInitial()) {
    on<ClaimLookupRequested>(_onLookup);
    on<ClaimCodeResendRequested>(_onResend);
    on<ClaimSubmitted>(_onSubmit);
  }

  final AuthRepo _authRepo;

  ClaimReady? _ready;

  Future<void> _onLookup(
    ClaimLookupRequested event,
    Emitter<ClaimState> emit,
  ) async {
    final id = normalizeAuthIdentifier(event.identifier);
    if (id == null) {
      emit(ClaimMessage('تأكد من صحة رقم الهاتف أو البريد الإلكتروني'));
      emit(_ready ?? ClaimInitial());
      return;
    }
    emit(ClaimLookingUp());
    final res = await _authRepo.claimLookup(identifier: id);
    res.fold(
      (failure) {
        emit(ClaimMessage(claimFailureMessage(failure)));
        emit(ClaimInitial());
      },
      (lookup) {
        if (!lookup.claimable || lookup.prefill == null) {
          _ready = null;
          emit(ClaimNotClaimable(id));
          return;
        }
        _ready = ClaimReady(identifier: id, lookup: lookup);
        emit(_ready!);
      },
    );
  }

  Future<void> _onResend(
    ClaimCodeResendRequested event,
    Emitter<ClaimState> emit,
  ) async {
    final ready = _ready;
    if (ready == null) return;
    final res = await _authRepo.claimSendCode(identifier: ready.identifier);
    res.fold(
      (failure) => emit(ClaimMessage(claimFailureMessage(failure))),
      (_) => emit(ClaimMessage('أعدنا إرسال الرمز', isError: false)),
    );
    emit(ready);
  }

  Future<void> _onSubmit(
    ClaimSubmitted event,
    Emitter<ClaimState> emit,
  ) async {
    final ready = _ready;
    emit(ClaimSubmitting());
    final res = await _authRepo.claimComplete(event.params);
    res.fold(
      (failure) {
        emit(ClaimMessage(claimFailureMessage(failure)));
        emit(ready ?? ClaimInitial());
      },
      (session) => emit(ClaimSuccess(session)),
    );
  }
}

/// Arabic message for a failed claim call. Server text is used only when it
/// is already Arabic.
String claimFailureMessage(Failure f) {
  if (f is ConflictFailure) {
    switch (f.apiCode) {
      case 'ACCOUNT_ALREADY_CLAIMED':
        return arabicServerMessage(f.message) ??
            'تمت مطالبة هذا الحساب للتو. سجّل الدخول ببياناتك.';
      case 'ACCOUNT_CONFLICT':
        return arabicServerMessage(f.message) ??
            'تعذّر إكمال الحساب، تواصل مع الدعم.';
    }
  }
  if (f is ValidationFailure) {
    return arabicServerMessage(f.message) ??
        'تأكد من صحة الرمز والبيانات المدخلة';
  }
  if (f is ThrottledFailure) {
    return arabicServerMessage(f.message) ??
        'تجاوزت عدد المحاولات المسموح، حاول لاحقًا';
  }
  return getFailureMessage(f);
}
