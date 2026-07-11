// File: lib/features/authentication/presentation/providers/auth_provider.dart
import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/providers.dart';
import '../../domain/entities/user_entity.dart';

class AuthController extends StateNotifier<AsyncValue<UserEntity?>> {
  final Ref _ref;
  StreamSubscription? _subscription;

  AuthController(this._ref) : super(const AsyncValue.loading()) {
    _init();
  }

  void _init() {
    _subscription = _ref.read(authRepositoryProvider).authStateChanges.listen(
      (user) {
        state = AsyncValue.data(user);
      },
      onError: (err, stack) {
        state = AsyncValue.error(err, stack);
      },
    );
  }

  Future<void> signInAnonymously() async {
    state = const AsyncValue.loading();
    try {
      final user = await _ref.read(authRepositoryProvider).signInAnonymously();
      state = AsyncValue.data(user);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> saveUsername(String username) async {
    final currentUser = state.value;
    if (currentUser == null) return;
    state = const AsyncValue.loading();
    try {
      await _ref.read(authRepositoryProvider).saveUsername(currentUser.uid, username);
      // Wait for authStateChanges stream to emit new model with updated name,
      // but let's also fetch directly to ensure immediate UI update if desired
      final updatedUser = await _ref.read(authRepositoryProvider).getCurrentUser();
      state = AsyncValue.data(updatedUser);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> setOnlineStatus(bool isOnline) async {
    final currentUser = state.value;
    if (currentUser == null || currentUser.name.isEmpty) return;
    try {
      await _ref.read(authRepositoryProvider).setOnlineStatus(currentUser.uid, isOnline);
    } catch (_) {}
  }

  Future<void> signOut() async {
    state = const AsyncValue.loading();
    try {
      await _ref.read(authRepositoryProvider).signOut();
      state = const AsyncValue.data(null);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

final authControllerProvider = StateNotifierProvider<AuthController, AsyncValue<UserEntity?>>((ref) {
  return AuthController(ref);
});
