import '../models/app_user.dart';

/// Public sample accounts for this offline demo — never use real passwords.
/// Add or change demo readers here (same idea as the teacher's mock_users.dart).
abstract final class MockUsers {
  static const List<AppUser> accounts = [
    AppUser(
      id: 'BV-U1001',
      name: 'Ali Khan',
      email: 'ali@example.com',
      password: 'Reader@123',
      joinedOn: '2026-09-01',
    ),
    AppUser(
      id: 'BV-U1002',
      name: 'Nabi Khan',
      email: 'nabi@example.com',
      password: 'Reader@456',
      joinedOn: '2026-09-14',
    ),
  ];

  static const String disclosure =
      'Demo sign-in only. Accounts are saved on this device in plain text, '
      'so never use a real password.';
}
