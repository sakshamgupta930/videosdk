// File: lib/features/presence/presentation/providers/presence_provider.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/providers.dart';
import '../../../authentication/domain/entities/user_entity.dart';
import '../../../authentication/presentation/providers/auth_provider.dart';

final userSearchQueryProvider = StateProvider<String>((ref) => '');

final allUsersStreamProvider = StreamProvider<List<UserEntity>>((ref) {
  return ref.watch(presenceRepositoryProvider).getAllUsersStream();
});

final filteredUsersProvider = Provider<List<UserEntity>>((ref) {
  final usersAsync = ref.watch(allUsersStreamProvider);
  final query = ref.watch(userSearchQueryProvider).trim().toLowerCase();
  final currentUser = ref.watch(authControllerProvider).value;

  return usersAsync.maybeWhen(
    data: (users) {
      return users.where((user) {
        final isNotSelf = currentUser != null && user.uid != currentUser.uid;
        final hasName = user.name.isNotEmpty;
        final matchesQuery = user.name.toLowerCase().contains(query);
        return isNotSelf && hasName && matchesQuery;
      }).toList();
    },
    orElse: () => <UserEntity>[],
  );
});
