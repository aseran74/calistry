import 'dart:convert';

class AuthUser {
  const AuthUser({
    required this.id,
    required this.email,
    this.role = 'authenticated',
    this.providers = const [],
  });

  final String id;
  final String email;
  final String role;
  final List<String> providers;

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      // OAuth / providers pueden devolver id como String o no-string.
      id: json['id']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      role: json['role'] as String? ?? 'authenticated',
      providers: (json['providers'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'role': role,
      'providers': providers,
    };
  }
}

class AuthSession {
  const AuthSession({
    required this.accessToken,
    required this.refreshToken,
    required this.user,
  });

  final String accessToken;
  final String refreshToken;
  final AuthUser user;

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    return AuthSession(
      accessToken: json['accessToken'] as String? ?? '',
      refreshToken: json['refreshToken'] as String? ?? '',
      user: AuthUser.fromJson(
        Map<String, dynamic>.from(json['user'] as Map? ?? const {}),
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'accessToken': accessToken,
      'refreshToken': refreshToken,
      'user': user.toJson(),
    };
  }

  String encode() => jsonEncode(toJson());

  static AuthSession? decode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    return AuthSession.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }
}
