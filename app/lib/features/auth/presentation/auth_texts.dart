import 'package:mismetas/app/l10n/app_localizations.dart';
import 'package:mismetas/features/auth/domain/auth_failure.dart';

extension AuthTexts on AppLocalizations {
  String authFailure(AuthFailure failure) => switch (failure) {
    AuthFailure.offline => authOffline,
    AuthFailure.invalidEmail => authInvalidEmail,
    AuthFailure.invalidPassword => authInvalidPassword,
    AuthFailure.invalidCredentials => authInvalidCredentials,
    AuthFailure.emailTaken => authEmailTaken,
    AuthFailure.rateLimited => authRateLimited,
    AuthFailure.googleUnavailable => authGoogleUnavailable,
    AuthFailure.linkRequired => linkExplanation,
    AuthFailure.otherGoogleAccount => authOtherGoogleAccount,
    AuthFailure.codeInvalid => authCodeInvalid,
    AuthFailure.mailUnavailable => authMailUnavailable,
    AuthFailure.cancelled || AuthFailure.unexpected => authUnexpected,
  };
}
