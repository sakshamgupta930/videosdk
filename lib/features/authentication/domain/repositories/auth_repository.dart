// File: lib/features/authentication/domain/repositories/auth_repository.dart
import '../entities/user_entity.dart';

abstract class AuthRepository {
  Stream<UserEntity?> get authStateChanges;
  Future<UserEntity?> getCurrentUser();
  Future<UserEntity> signInAnonymously();
  Future<void> saveUsername(String uid, String username);
  Future<void> setOnlineStatus(String uid, bool isOnline);
  Future<void> signOut();
}
