import 'package:equatable/equatable.dart';

import '../../../domain/entities/auth_session.dart';
import '../../../domain/entities/claim.dart';

sealed class ClaimState extends Equatable {
  @override
  List<Object?> get props => [];
}

class ClaimInitial extends ClaimState {}

class ClaimLookingUp extends ClaimState {}

/// لا سجل قابل للمطالبة بهذا المعرّف (غير موجود، أو مسجّل ذاتيًا، أو محجوب).
class ClaimNotClaimable extends ClaimState {
  ClaimNotClaimable(this.identifier);
  final String identifier;

  @override
  List<Object?> get props => [identifier];
}

/// أُرسل الرمز؛ ننتظر إدخاله قبل عرض أي بيانات محفوظة.
class ClaimCodeStep extends ClaimState {
  ClaimCodeStep({required this.identifier, required this.lookup});
  final String identifier;
  final ClaimLookup lookup;

  @override
  List<Object?> get props => [identifier, lookup];
}

/// جاهز للمراجعة والإكمال. [claimToken] من التحقق؛ بدونه مع prefill = خادم قديم.
/// بلا prefill (سجل بلا قناة تحقق): يُدخل المستخدم بياناته بنفسه.
class ClaimReady extends ClaimState {
  ClaimReady({required this.identifier, required this.lookup, this.claimToken});
  final String identifier;
  final ClaimLookup lookup;
  final String? claimToken;

  /// الخادم القديم: الرمز يُرسل مع النموذج نفسه.
  bool get codeInForm =>
      claimToken == null && lookup.needsCode && lookup.prefill != null;

  @override
  List<Object?> get props => [identifier, lookup, claimToken];
}

class ClaimSubmitting extends ClaimState {}

/// Transient: shown as a message, then the previous state is restored.
class ClaimMessage extends ClaimState {
  ClaimMessage(this.message, {this.isError = true});
  final String message;
  final bool isError;

  @override
  List<Object?> get props => [message, isError];
}

class ClaimSuccess extends ClaimState {
  ClaimSuccess(this.session);
  final AuthenticatedSession session;

  @override
  List<Object?> get props => [session];
}
