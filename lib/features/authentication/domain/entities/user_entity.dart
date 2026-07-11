// File: lib/features/authentication/domain/entities/user_entity.dart
class UserEntity {
  final String uid;
  final String name;
  final bool isOnline;
  final DateTime lastSeen;

  const UserEntity({
    required this.uid,
    required this.name,
    required this.isOnline,
    required this.lastSeen,
  });
}
