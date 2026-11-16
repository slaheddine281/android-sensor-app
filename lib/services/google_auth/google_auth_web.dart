import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import 'google_auth_types.dart';

/// Implémentation Web pour Google Auth
class GoogleAuthPlatformImpl {
  static Future<GoogleUserInfo?> signIn() async {
    try {
      // Sur le Web, si Supabase est initialisé, déléguer à signInWithOAuth
      try {
        final client = Supabase.instance.client;
        await client.auth.signInWithOAuth(
          OAuthProvider.google,
          redirectTo: kIsWeb ? null : GoogleAuthConfig.redirectUri,
        );
        return null; // La redirection gère le rechargement de page sur le Web
      } catch (_) {
        // Fallback d'ouverture directe
        final authUri = Uri.https('accounts.google.com', '/o/oauth2/v2/auth', {
          'client_id': GoogleAuthConfig.clientId,
          'redirect_uri': GoogleAuthConfig.redirectUri,
          'response_type': 'code',
          'scope': 'openid email profile',
        });
        await launchUrl(authUri, mode: LaunchMode.platformDefault);
        return null;
      }
    } catch (e) {
      debugPrint('GoogleAuthPlatformImpl (web) error: $e');
      rethrow;
    }
  }
}

