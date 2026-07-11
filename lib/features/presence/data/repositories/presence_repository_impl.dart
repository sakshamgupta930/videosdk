// File: lib/features/presence/data/repositories/presence_repository_impl.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectnow/features/authentication/data/models/user_model.dart';
import 'package:connectnow/features/authentication/domain/entities/user_entity.dart';
import 'package:connectnow/features/presence/domain/repositories/presence_repository.dart';

class PresenceRepositoryImpl implements PresenceRepository {
  final FirebaseFirestore _firestore;

  PresenceRepositoryImpl({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Stream<List<UserEntity>> getAllUsersStream() {
    return _firestore
        .collection('users')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => UserModel.fromMap(doc.data()))
          .toList();
    });
  }
}
