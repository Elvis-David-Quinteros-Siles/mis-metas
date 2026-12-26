import 'package:google_sign_in/google_sign_in.dart';

/// Google no pudo identificar a la persona, por la red o por la configuración.
class GoogleException implements Exception {
  const GoogleException();
}

/// Abre el selector de cuentas de Google. Da un token que solo sirve para
/// nuestro servidor, o nulo si la persona cancela.
class GoogleTokens {
  GoogleTokens(this._serverClientId);

  final String _serverClientId;
  Future<void>? _ready;

  Future<String?> call() async {
    final google = GoogleSignIn.instance;
    try {
      await (_ready ??= google.initialize(serverClientId: _serverClientId));
      final account = await google.authenticate();
      final token = account.authentication.idToken;
      if (token == null) throw const GoogleException();
      return token;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      throw const GoogleException();
    }
  }
}
