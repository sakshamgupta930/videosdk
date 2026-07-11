// File: lib/features/authentication/data/repositories/auth_repository_impl.dart
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../models/user_model.dart';

class AuthRepositoryImpl implements AuthRepository {
  final fb.FirebaseAuth _firebaseAuth;
  final FirebaseFirestore _firestore;

  AuthRepositoryImpl({
    fb.FirebaseAuth? firebaseAuth,
    FirebaseFirestore? firestore,
  })  : _firebaseAuth = firebaseAuth ?? fb.FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Stream<UserEntity?> get authStateChanges {
    return _firebaseAuth.authStateChanges().asyncMap((fbUser) async {
      if (fbUser == null) return null;
      try {
        final doc = await _firestore.collection('users').doc(fbUser.uid).get();
        if (doc.exists && doc.data() != null) {
          return UserModel.fromMap(doc.data()!);
        } else {
          return UserModel(
            uid: fbUser.uid,
            name: '',
            isOnline: true,
            lastSeen: DateTime.now(),
          );
        }
      } catch (e) {
        return UserModel(
          uid: fbUser.uid,
          name: '',
          isOnline: true,
          lastSeen: DateTime.now(),
        );
      }
    });
  }

  @override
  Future<UserEntity?> getCurrentUser() async {
    final fbUser = _firebaseAuth.currentUser;
    if (fbUser == null) return null;
    final doc = await _firestore.collection('users').doc(fbUser.uid).get();
    if (doc.exists && doc.data() != null) {
      return UserModel.fromMap(doc.data()!);
    }
    return UserModel(
      uid: fbUser.uid,
      name: '',
      isOnline: true,
      lastSeen: DateTime.now(),
    );
  }

  @override
  Future<UserEntity> signInAnonymously() async {
    final credential = await _firebaseAuth.signInAnonymously();
    final fbUser = credential.user!;
    final userRef = _firestore.collection('users').doc(fbUser.uid);
    
    final doc = await userRef.get();
    UserModel user;
    if (doc.exists && doc.data() != null) {
      user = UserModel.fromMap(doc.data()!).copyWith(isOnline: true, lastSeen: DateTime.now());
    } else {
      user = UserModel(
        uid: fbUser.uid,
        name: '',
        isOnline: true,
        lastSeen: DateTime.now(),
      );
    }
    await userRef.set(user.toMap(), SetOptions(merge: true));
    return user;
  }

  @override
  Future<void> saveUsername(String uid, String username) async {
    await _firestore.collection('users').doc(uid).set({
      'name': username,
      'uid': uid,
      'isOnline': true,
      'lastSeen': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Future<void> setOnlineStatus(String uid, bool isOnline) async {
    await _firestore.collection('users').doc(uid).set({
      'isOnline': isOnline,
      'lastSeen': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Future<void> signOut() async {
    final uid = _firebaseAuth.currentUser?.uid;
    if (uid != null) {
      await setOnlineStatus(uid, false);
    }
    await _firebaseAuth.signOut();
  }
}
