/// Configuration et types pour l'authentification Google OAuth 2.0
class GoogleAuthConfig {
  GoogleAuthConfig._();

  static const String clientId =
      'REPLACE_WITH_GOOGLE_CLIENT_ID';
  static const String clientSecret = 'REPLACE_WITH_GOOGLE_CLIENT_SECRET';
  static const String redirectUri = 'http://127.0.0.1:8000/google/callback';
  static const int port = 8000;
  static const String callbackPath = '/google/callback';
}

/// Informations récupérées après authentification Google réussie
class GoogleUserInfo {
  final String id;
  final String email;
  final String name;
  final String? picture;
  final String? idToken;
  final String? accessToken;

  const GoogleUserInfo({
    required this.id,
    required this.email,
    required this.name,
    this.picture,
    this.idToken,
    this.accessToken,
  });

  factory GoogleUserInfo.fromMap(
    Map<String, dynamic> map, {
    String? idToken,
    String? accessToken,
  }) {
    return GoogleUserInfo(
      id: (map['sub'] ?? map['id'] ?? '').toString(),
      email: (map['email'] ?? '').toString(),
      name: (map['name'] ?? map['given_name'] ?? '').toString(),
      picture: map['picture'] as String?,
      idToken: idToken,
      accessToken: accessToken,
    );
  }

  @override
  String toString() =>
      'GoogleUserInfo(email: $email, name: $name, id: $id)';
}

