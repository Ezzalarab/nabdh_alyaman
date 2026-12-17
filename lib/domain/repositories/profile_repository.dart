import 'dart:io';

import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';
import '../../presentation/widgets/setting/profile_body.dart';
import '../entities/donor.dart';

abstract class ProfileRepository {
  Future<Either<Failure, Donor>> getDataToProfilePage();

  /// Saves only the given switches (`isShown`, `isPhoneShown`, `isGpsOn`) and
  /// returns the profile as the server now has it.
  Future<Either<Failure, Donor>> updateSettings(Map<String, Object?> changes);

  Future<Either<Failure, Unit>> sendBasicDataProfileSectionOne({
    required ProfileLocalData profileLocalData,
  });

  Future<Either<Failure, Donor>> uploadDonorProfileImage({required File file});
}
