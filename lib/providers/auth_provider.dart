import 'package:flutter_riverpod/flutter_riverpod.dart';

class MockUser {
  final String uid;
  final String email;

  MockUser({
    required this.uid,
    required this.email,
  });
}

final authStateProvider = Provider<MockUser?>((ref) {
  return MockUser(uid: 'mock_uid', email: 'mock_user@example.com');
});

final currentUserProvider = Provider<MockUser?>((ref) {
  return ref.watch(authStateProvider);
});
