import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import 'google_auth_types.dart';

/// Implémentation native (Android, iOS, Windows, macOS, Linux)
/// utilisant un serveur loopback local sur le port 8000 pour capturer le code OAuth Google.
class GoogleAuthPlatformImpl {
  static Future<GoogleUserInfo?> signIn() async {
    HttpServer? server;
    try {
      // 1. Démarrer le serveur HTTP local éphémère sur 127.0.0.1:8000
      server = await HttpServer.bind(
        InternetAddress.loopbackIPv4,
        GoogleAuthConfig.port,
        shared: true,
      );

      final state = _generateRandomState();
      final completer = Completer<String?>();

      // Écouter la redirection de Google
      server.listen((HttpRequest request) async {
        final uri = request.uri;
        if (uri.path == GoogleAuthConfig.callbackPath ||
            uri.path == '${GoogleAuthConfig.callbackPath}/') {
          final query = uri.queryParameters;
          final error = query['error'];
          final code = query['code'];

          request.response.statusCode = HttpStatus.ok;
          request.response.headers.contentType = ContentType.html;

          if (error != null) {
            request.response.write(_buildErrorHtml(error));
            await request.response.close();
            if (!completer.isCompleted) completer.complete(null);
            return;
          }

          request.response.write(_buildSuccessHtml());
          await request.response.close();

          if (!completer.isCompleted) completer.complete(code);
        } else {
          request.response.statusCode = HttpStatus.notFound;
          await request.response.close();
        }
      });

      // 2. Construire l'URL d'autorisation Google OAuth 2.0
      final authUri = Uri.https('accounts.google.com', '/o/oauth2/v2/auth', {
        'client_id': GoogleAuthConfig.clientId,
        'redirect_uri': GoogleAuthConfig.redirectUri,
        'response_type': 'code',
        'scope': 'openid email profile',
        'access_type': 'offline',
        'state': state,
        'prompt': 'select_account',
      });

      // 3. Ouvrir le navigateur externe pour le consentement Google
      final launched = await launchUrl(
        authUri,
        mode: LaunchMode.externalApplication,
      );

      if (!launched) {
        throw Exception(
            "Impossible d'ouvrir le navigateur pour l'authentification Google.");
      }

      // 4. Attendre le code d'autorisation (timeout 90 secondes)
      final code = await completer.future.timeout(
        const Duration(seconds: 90),
        onTimeout: () => null,
      );

      if (code == null || code.isEmpty) {
        return null;
      }

      // 5. Échanger le code contre un jeton d'accès (access_token & id_token)
      final tokenResponse = await http.post(
        Uri.parse('https://oauth2.googleapis.com/token'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'code': code,
          'client_id': GoogleAuthConfig.clientId,
          'client_secret': GoogleAuthConfig.clientSecret,
          'redirect_uri': GoogleAuthConfig.redirectUri,
          'grant_type': 'authorization_code',
        },
      ).timeout(const Duration(seconds: 15));

      if (tokenResponse.statusCode != 200) {
        debugPrint(
            'Google token exchange failed (${tokenResponse.statusCode}): ${tokenResponse.body}');
        throw Exception(
            'Erreur lors de la récupération des jetons Google (${tokenResponse.statusCode}).');
      }

      final tokenData = jsonDecode(tokenResponse.body) as Map<String, dynamic>;
      final accessToken = tokenData['access_token'] as String?;
      final idToken = tokenData['id_token'] as String?;

      if (accessToken == null || accessToken.isEmpty) {
        throw Exception('Jeton d\'accès Google manquant dans la réponse.');
      }

      // 6. Récupérer le profil utilisateur depuis l'endpoint userinfo
      final userinfoResponse = await http.get(
        Uri.parse('https://www.googleapis.com/oauth2/v3/userinfo'),
        headers: {'Authorization': 'Bearer $accessToken'},
      ).timeout(const Duration(seconds: 15));

      if (userinfoResponse.statusCode != 200) {
        throw Exception(
            'Erreur lors de la récupération du profil Google (${userinfoResponse.statusCode}).');
      }

      final userData =
          jsonDecode(userinfoResponse.body) as Map<String, dynamic>;

      return GoogleUserInfo.fromMap(
        userData,
        idToken: idToken,
        accessToken: accessToken,
      );
    } catch (e) {
      debugPrint('GoogleAuthPlatformImpl.signIn error: $e');
      rethrow;
    } finally {
      try {
        await server?.close(force: true);
      } catch (_) {}
    }
  }

  static String _generateRandomState() {
    final rand = Random.secure();
    final values = List<int>.generate(16, (i) => rand.nextInt(256));
    return base64UrlEncode(values);
  }

  static String _buildSuccessHtml() {
    return '''
<!DOCTYPE html>
<html lang="fr">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>StepQuest - Connexion réussie</title>
  <style>
    body {
      font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
      background: #07111E;
      color: #FFFFFF;
      display: flex;
      align-items: center;
      justify-content: center;
      height: 100vh;
      margin: 0;
    }
    .card {
      background: #0F2236;
      border-radius: 20px;
      padding: 36px 28px;
      text-align: center;
      max-width: 360px;
      box-shadow: 0 10px 30px rgba(0,0,0,0.5);
      border: 1px solid #1E3A8A;
    }
    .icon {
      width: 64px;
      height: 64px;
      background: rgba(16, 185, 129, 0.15);
      border-radius: 50%;
      display: inline-flex;
      align-items: center;
      justify-content: center;
      font-size: 32px;
      color: #10B981;
      margin-bottom: 20px;
    }
    h1 {
      font-size: 20px;
      margin: 0 0 10px;
      font-weight: 700;
    }
    p {
      color: #94A3B8;
      font-size: 14px;
      line-height: 1.5;
      margin: 0;
    }
  </style>
</head>
<body>
  <div class="card">
    <div class="icon">&#10003;</div>
    <h1>Connexion réussie !</h1>
    <p>Votre compte Google a été authentifié avec succès.<br><br>Vous pouvez fermer cette fenêtre et revenir sur <strong>StepQuest</strong>.</p>
  </div>
</body>
</html>
''';
  }

  static String _buildErrorHtml(String error) {
    return '''
<!DOCTYPE html>
<html lang="fr">
<head>
  <meta charset="utf-8">
  <title>StepQuest - Connexion annulée</title>
  <style>
    body { font-family: sans-serif; background: #07111E; color: #FFF; display: flex; align-items: center; justify-content: center; height: 100vh; margin: 0; }
    .card { background: #0F2236; border-radius: 16px; padding: 30px; text-align: center; max-width: 340px; border: 1px solid #EF4444; }
    h1 { color: #EF4444; font-size: 18px; }
    p { color: #94A3B8; font-size: 13px; }
  </style>
</head>
<body>
  <div class="card">
    <h1>Connexion annulée</h1>
    <p>La connexion avec Google n'a pas pu aboutir ($error). Veuillez retourner dans l'application StepQuest.</p>
  </div>
</body>
</html>
''';
  }
}

