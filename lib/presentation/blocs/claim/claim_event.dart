import 'package:equatable/equatable.dart';

import '../../../domain/entities/claim.dart';

sealed class ClaimEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

/// المستخدم كتب رقمه/بريده (أو جاء من تسجيل الدخول به).
class ClaimLookupRequested extends ClaimEvent {
  ClaimLookupRequested(this.identifier);
  final String identifier;

  @override
  List<Object?> get props => [identifier];
}

/// المستخدم أدخل رمز التحقق.
class ClaimCodeSubmitted extends ClaimEvent {
  ClaimCodeSubmitted(this.code);
  final String code;

  @override
  List<Object?> get props => [code];
}

class ClaimCodeResendRequested extends ClaimEvent {}

class ClaimSubmitted extends ClaimEvent {
  ClaimSubmitted(this.params);
  final ClaimCompleteParams params;

  @override
  List<Object?> get props => [params];
}
