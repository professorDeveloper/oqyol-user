import 'auth_tokens.dart';

sealed class VerifyOtpResult {
  const VerifyOtpResult();
}

class VerifyOtpAuthenticated extends VerifyOtpResult {
  final AuthTokens tokens;
  const VerifyOtpAuthenticated(this.tokens);
}

class VerifyOtpRegistrationRequired extends VerifyOtpResult {
  final String registerToken;
  const VerifyOtpRegistrationRequired(this.registerToken);
}
