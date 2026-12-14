import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/auth/auth_identifier.dart';
import '../../../core/error/failures.dart';
import '../../../domain/entities/claim.dart';
import '../../../domain/repositories/auth_repo.dart';

sealed class IdentifyState extends Equatable {
  const IdentifyState();
  @override
  List<Object?> get props => [];
}

class IdentifyIdle extends IdentifyState {
  const IdentifyIdle();
}

class IdentifyLoading extends IdentifyState {
  const IdentifyLoading();
}

/// الخادم حدّد الخطوة التالية للمعرّف [identifier] (مطبَّع).
class IdentifyDone extends IdentifyState {
  const IdentifyDone(this.identifier, this.result);
  final String identifier;
  final IdentifyResult result;

  @override
  List<Object?> get props => [identifier, result];
}

/// تعذّر التحديد. [legacyServer] = الخادم لا يعرف identify، فنتصرّف كما قبل
/// (نموذج الدخول بكلمة المرور، والتوجيه عند أول رفض).
class IdentifyFailed extends IdentifyState {
  const IdentifyFailed(
    this.identifier,
    this.failure, {
    this.legacyServer = false,
  });
  final String identifier;
  final Failure failure;
  final bool legacyServer;

  @override
  List<Object?> get props => [identifier, failure, legacyServer];
}

/// يسأل الخادم ماذا يعرض بعد كتابة الهاتف/البريد: دخول أو مطالبة أو تسجيل.
class IdentifyCubit extends Cubit<IdentifyState> {
  IdentifyCubit({required AuthRepo authRepo})
    : _authRepo = authRepo,
      super(const IdentifyIdle());

  final AuthRepo _authRepo;

  Future<void> identify(String raw) async {
    final id = normalizeAuthIdentifier(raw);
    if (id == null) {
      emit(IdentifyFailed(raw, ValidationFailure()));
      return;
    }
    emit(const IdentifyLoading());
    final res = await _authRepo.identify(identifier: id);
    emit(
      res.fold(
        (f) => IdentifyFailed(id, f, legacyServer: f is NotFoundFailure),
        (r) => IdentifyDone(id, r),
      ),
    );
  }

  void reset() => emit(const IdentifyIdle());
}
