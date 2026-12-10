/// A local demo account.
///
/// IMPORTANT: this is a classroom simulation. The password is stored as plain
/// text on the device, which is NOT secure — only ever use demo passwords.
class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.password,
    required this.joinedOn,
  });

  final String id;
  final String name;
  final String email;
  final String password;

  /// Date the account was created, written as yyyy-MM-dd.
  final String joinedOn;

  /// First letters of the first two words, e.g. "Ayesha Khan" -> "AK".
  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    final letters = parts.where((part) => part.isNotEmpty).take(2).map((part) => part[0]);
    return letters.join().toUpperCase();
  }

  /// Converts the user into a Map so it can be saved as JSON text.
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'password': password,
    'joinedOn': joinedOn,
  };

  /// Rebuilds a user from saved JSON. Missing values become empty strings
  /// instead of crashing the app.
  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
    id: json['id'] as String? ?? '',
    name: json['name'] as String? ?? 'Reader',
    email: json['email'] as String? ?? '',
    password: json['password'] as String? ?? '',
    joinedOn: json['joinedOn'] as String? ?? '',
  );
}
