import '../../../admin/domain/models/verification_request.dart';

class TrustEngine {
  static const double identityBoost = 30.0;
  static const double studentBoost = 20.0;
  static const double professionalBoost = 15.0;

  /// Calculates the delta to be added to the trustScore based on verification type and status.
  static double getTrustBoost(AdminVerificationType type, AdminVerificationStatus status) {
    if (status != AdminVerificationStatus.approved) return 0.0;

    switch (type) {
      case AdminVerificationType.identity:
        return identityBoost;
      case AdminVerificationType.student:
        return studentBoost;
      case AdminVerificationType.professional:
        return professionalBoost;
    }
  }

  /// Maps AdminVerificationStatus to the corresponding database field value for users.
  static String mapVerificationStatusToDb(AdminVerificationStatus status) {
    return status.name;
  }
}
