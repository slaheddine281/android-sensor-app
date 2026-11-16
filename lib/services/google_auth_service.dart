import 'google_auth/google_auth_types.dart';
import 'google_auth/google_auth_io.dart'
    if (dart.library.js_interop) 'google_auth/google_auth_web.dart';

export 'google_auth/google_auth_types.dart';

/// Service public d'authentification Google OAuth pour StepQuest
class GoogleAuthService {
  GoogleAuthService._();

  /// Démarre le flux de connexion Google et renvoie les informations de l'utilisateur
  static Future<GoogleUserInfo?> signIn() async {
    return GoogleAuthPlatformImpl.signIn();
  }
}

