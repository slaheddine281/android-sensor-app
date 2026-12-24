import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'google_auth_types.dart';

/// Implémentation Web pour Google Auth.
class GoogleAuthPlatformImpl {
  static Future<GoogleUserInfo?> signIn() async {
    try {
      await Supabase.instance.client.auth.signInWithOAuth(
        OAuthProvider.google,
      );
      return null;
    } catch (e) {
      debugPrint('GoogleAuthPlatformImpl (web) error: $e');
      rethrow;
    }
  }
}
