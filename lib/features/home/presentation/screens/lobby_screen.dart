// File: lib/features/home/presentation/screens/lobby_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../authentication/presentation/providers/auth_provider.dart';
import '../../../authentication/presentation/screens/splash_screen.dart';
import '../../../call/presentation/providers/call_provider.dart';
import '../../../call/presentation/screens/incoming_call_screen.dart';
import '../../../call/presentation/screens/pre_join_screen.dart';
import '../../../call/presentation/screens/active_call_screen.dart';
import '../../../presence/presentation/providers/presence_provider.dart';

class LobbyScreen extends ConsumerStatefulWidget {
  const LobbyScreen({super.key});

  @override
  ConsumerState<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends ConsumerState<LobbyScreen> with WidgetsBindingObserver {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Set status online on startup
    _setPresence(true);
    _searchController = TextEditingController(text: ref.read(userSearchQueryProvider));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _setPresence(true);
    } else {
      _setPresence(false);
    }
  }

  void _setPresence(bool isOnline) {
    ref.read(authControllerProvider.notifier).setOnlineStatus(isOnline);
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final users = ref.watch(filteredUsersProvider);

    // Listen for call transitions
    ref.listen(callControllerProvider, (previous, next) {
      if (next.status == 'incoming' && next.activeCall != null) {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const IncomingCallScreen()),
        );
      } else if ((next.status == 'calling' || next.status == 'connecting' || next.status == 'connected') &&
          next.activeCall != null &&
          ModalRoute.of(context)?.isCurrent == true) {
        // If we are currently on Lobby and status changes to active states, navigate to ActiveCallScreen
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const ActiveCallScreen()),
        );
      }
    });

    final currentUser = authState.value;
    if (currentUser == null) {
      return const SplashScreen();
    }

    return Scaffold(
      backgroundColor: const Color(0xFF0F2027),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Row(
          children: [
            CircleAvatar(
              backgroundColor: Colors.cyanAccent,
              foregroundColor: const Color(0xFF0F2027),
              child: Text(
                currentUser.name.isNotEmpty ? currentUser.name[0].toUpperCase() : 'U',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  currentUser.name,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Colors.greenAccent,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Text(
                      'Online',
                      style: TextStyle(fontSize: 12, color: Colors.white70),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white70),
            onPressed: () async {
              await ref.read(authControllerProvider.notifier).signOut();
              if (context.mounted) {
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (_) => const SplashScreen()),
                );
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              onChanged: (val) => ref.read(userSearchQueryProvider.notifier).state = val,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Search users...',
                hintStyle: TextStyle(color: Colors.white.withAlpha(102)),
                prefixIcon: const Icon(Icons.search, color: Colors.white70),
                filled: true,
                fillColor: Colors.white.withAlpha(15),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
              ),
            ),
          ),
          Expanded(
            child: users.isEmpty
                ? Center(
                    child: Text(
                      'No users available',
                      style: TextStyle(color: Colors.white.withAlpha(128)),
                    ),
                  )
                : ListView.builder(
                    itemCount: users.length,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemBuilder: (context, index) {
                      final user = users[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                        decoration: BoxDecoration(
                          color: Colors.white.withAlpha(10),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white.withAlpha(13)),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: Colors.white.withAlpha(26),
                              foregroundColor: Colors.white,
                              child: Text(user.name.isNotEmpty ? user.name[0].toUpperCase() : 'U'),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    user.name,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 16,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      Container(
                                        width: 8,
                                        height: 8,
                                        decoration: BoxDecoration(
                                          color: user.isOnline ? Colors.greenAccent : Colors.white24,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        user.isOnline ? 'Online' : 'Offline',
                                        style: TextStyle(
                                          color: user.isOnline ? Colors.greenAccent : Colors.white38,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.videocam_rounded, color: Colors.cyanAccent),
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => PreJoinScreen(
                                      targetUserId: user.uid,
                                      targetUserName: user.name,
                                      isIncoming: false,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
