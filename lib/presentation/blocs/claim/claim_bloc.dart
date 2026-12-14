import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/auth/auth_identifier.dart';
import '../../../core/error/failures.dart';
import '../../../domain/entities/claim.dart';
import '../../../domain/repositories/auth_repo.dart';
import 'claim_event.dart';
import 'claim_state.dart';

/// Claim flow for imported donors: start (code sent) → verify code → review/edit → complete.
class ClaimBloc extends Bloc<ClaimEvent, ClaimState> {
  ClaimBloc({required AuthRepo authRepo})
    : _authRepo = authRepo,
      super(ClaimInitial()) {
    on<ClaimLookupRequested>(_onLookup);
    on<ClaimCodeSubmitted>(_onCode);
    on<ClaimCodeResendRequested>(_onResend);
    on<ClaimSubmitted>(_onSubmit);
  }

  final AuthRepo _authRepo;

  /// آخر حالة مستقرة (خطوة الرمز أو النموذج) لاستعادتها بعد رسالة عابرة.
  ClaimState? _stable;
  String? _identifier;

  Future<void> _onLookup(
    ClaimLookupRequested event,
    Emitter<ClaimState> emit,
  ) async {
    final id = normalizeAuthIdentifier(event.identifier);
    if (id == null) {
      emit(ClaimMessage('تأكد من صحة رقم الهاتف أو البريد الإلكتروني'));
      emit(_stable ?? ClaimInitial());
      return;
    }
    emit(ClaimLookingUp());
    var res = await _authRepo.claimStart(identifier: id);
    // خادم قديم بلا claim/start: المسار القديم (البيانات مع النموذج).
    if (res.fold((f) => f is NotFoundFailure, (_) => false)) {
      res = await _authRepo.claimLookup(identifier: id);
    }
    res.fold(
      (failure) {
        emit(ClaimMessage(claimFailureMessage(failure)));
        emit(ClaimInitial());
      },
      (lookup) {
        if (!lookup.claimable) {
          _stable = null;
          emit(ClaimNotClaimable(id));
          return;
        }
        _identifier = id;
        _stable = lookup.needsCode && lookup.prefill == null
            ? ClaimCodeStep(identifier: id, lookup: lookup)
            : ClaimReady(identifier: id, lookup: lookup);
        emit(_stable!);
      },
    );
  }

  Future<void> _onCode(
    ClaimCodeSubmitted event,
    Emitter<ClaimState> emit,
  ) async {
    final step = _stable;
    if (step is! ClaimCodeStep) return;
    emit(ClaimLookingUp());
    final res = await _authRepo.claimVerify(
      identifier: step.identifier,
      code: event.code,
    );
    res.fold(
      (failure) {
        emit(ClaimMessage(claimFailureMessage(failure)));
        emit(step);
      },
      (verified) {
        _stable = ClaimReady(
          identifier: step.identifier,
          lookup: ClaimLookup(
            claimable: true,
            verification: step.lookup.verification,
            masked: step.lookup.masked,
            prefill: verified.prefill,
          ),
          claimToken: verified.claimToken,
        );
        emit(_stable!);
      },
    );
  }

  Future<void> _onResend(
    ClaimCodeResendRequested event,
    Emitter<ClaimState> emit,
  ) async {
    final id = _identifier;
    final stable = _stable;
    if (id == null || stable == null) return;
    final res = await _authRepo.claimSendCode(identifier: id);
    res.fold(
      (failure) => emit(ClaimMessage(claimFailureMessage(failure))),
      (_) => emit(ClaimMessage('أعدنا إرسال الرمز', isError: false)),
    );
    emit(stable);
  }

  Future<void> _onSubmit(ClaimSubmitted event, Emitter<ClaimState> emit) async {
    final ready = _stable;
    emit(ClaimSubmitting());
    final res = await _authRepo.claimComplete(event.params);
    res.fold((failure) {
      emit(ClaimMessage(claimFailureMessage(failure)));
      emit(ready ?? ClaimInitial());
    }, (session) => emit(ClaimSuccess(session)));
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
