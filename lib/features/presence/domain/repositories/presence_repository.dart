// File: lib/features/presence/domain/repositories/presence_repository.dart
import 'package:connectnow/features/authentication/domain/entities/user_entity.dart';

abstract class PresenceRepository {
  Stream<List<UserEntity>> getAllUsersStream();
}
