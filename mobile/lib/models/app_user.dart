/// Modèle utilisateur renvoyé par GET /auth/me/.
class AppUser {
  final int id;
  final String username;
  final String telephone;
  final String role; // 'client' ou 'prestataire'

  AppUser({
    required this.id,
    required this.username,
    required this.telephone,
    required this.role,
  });

  bool get estClient => role == 'client';
  bool get estPrestataire => role == 'prestataire';

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: json['id'] as int,
      username: json['username'] as String,
      telephone: json['telephone'] as String? ?? '',
      role: json['role'] as String,
    );
  }

  /// Utilisé uniquement pour la mise en cache locale du profil (voir
  /// CacheService), afin de rester connecté hors ligne.
  Map<String, dynamic> toJson() => {
    'id': id,
    'username': username,
    'telephone': telephone,
    'role': role,
  };
}
