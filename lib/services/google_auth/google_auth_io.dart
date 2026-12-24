import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'google_auth_types.dart';

/// Implémentation native (Android, iOS, Windows, macOS, Linux) via Supabase OAuth.
class GoogleAuthPlatformImpl {
  static Future<GoogleUserInfo?> signIn() async {
    final client = Supabase.instance.client;
    final signedIn = Completer<User?>();
    final subscription = client.auth.onAuthStateChange.listen(
      (authState) {
        if (authState.event == AuthChangeEvent.signedIn &&
            authState.session != null &&
            !signedIn.isCompleted) {
          signedIn.complete(authState.session!.user);
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        if (!signedIn.isCompleted) {
          signedIn.completeError(error, stackTrace);
        }
      },
    );

    try {
      final launched = await client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: GoogleAuthConfig.redirectUri,
      );
      if (!launched) return null;

      final user = await signedIn.future.timeout(
        const Duration(seconds: 90),
        onTimeout: () => null,
      );
      if (user == null) return null;

      final metadata = user.userMetadata ?? const <String, dynamic>{};
      return GoogleUserInfo(
        id: user.id,
        email: user.email ?? '',
        name: (metadata['name'] ?? metadata['full_name'] ?? '').toString(),
        picture: (metadata['picture'] ?? metadata['avatar_url'])?.toString(),
      );
    } finally {
      await subscription.cancel();
    }
  }
}
