/// Represents an authenticated BookVerse user.
class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.password,
    required this.joinedOn,
    this.role = 'reader',
  });

  final String id;
  final String name;
  final String email;

  /// Kept for compatibility with existing local demo features.
  /// Backend authentication does not store the user's password here.
  final String password;

  /// Account creation date in yyyy-MM-dd format.
  final String joinedOn;

  /// User role returned by the FastAPI backend.
  /// Supported roles: reader, admin.
  final String role;

  /// Checks whether this account has administrator privileges.
  bool get isAdmin => role.toLowerCase() == 'admin';

  /// Checks whether this account is a regular reader.
  bool get isReader => !isAdmin;

  /// First letters of the first two words.
  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));

    final letters = parts
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0]);

    return letters.join().toUpperCase();
  }

  /// Converts the user into JSON.
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'password': password,
    'joinedOn': joinedOn,
    'role': role,
  };

  /// Rebuilds a user from JSON.
  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Reader',
      email: json['email']?.toString() ?? '',
      password: json['password']?.toString() ?? '',
      joinedOn: json['joinedOn']?.toString() ?? '',
      role: json['role']?.toString() ?? 'reader',
    );
  }
}
