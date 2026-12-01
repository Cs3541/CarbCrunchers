import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

class IncomingFriendRequestNotification extends StatelessWidget {
  const IncomingFriendRequestNotification({
    required this.onTap,
    super.key,
  });

  static const _primaryColor = Color(0xFF1F5DA8);
  static const _accentColor = Color(0xFFB45309);

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final auth = FirebaseAuth.instance;
    final database = FirebaseDatabase.instance;

    return StreamBuilder<User?>(
      stream: auth.authStateChanges(),
      initialData: auth.currentUser,
      builder: (context, userSnapshot) {
        final user = userSnapshot.data;
        if (user == null) return const SizedBox.shrink();

        return StreamBuilder<DatabaseEvent>(
          stream: database.ref('friendRequests/${user.uid}').onValue,
          builder: (context, requestSnapshot) {
            if (requestSnapshot.hasError) {
              return const Padding(
                padding: EdgeInsets.only(top: 12),
                child: Text('Could not load incoming friend requests.'),
              );
            }

            final value = requestSnapshot.data?.snapshot.value;
            final count = value is Map
                ? value.entries
                      .where(
                        (entry) =>
                            entry.key is String &&
                            entry.key != user.uid &&
                            entry.value is Map,
                      )
                      .length
                : 0;
            if (count == 0) return const SizedBox.shrink();

            return Card(
              margin: const EdgeInsets.only(top: 12),
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: _accentColor, width: 2),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.notifications_active_outlined,
                        color: _accentColor,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Incoming friend requests',
                          style: TextStyle(
                            color: _accentColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      CircleAvatar(
                        radius: 14,
                        backgroundColor: _primaryColor,
                        child: Text(
                          '$count',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.chevron_right, color: _primaryColor),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class IncomingFriendRequests extends StatefulWidget {
  const IncomingFriendRequests({super.key});

  @override
  State<IncomingFriendRequests> createState() => _IncomingFriendRequestsState();
}

class _IncomingFriendRequestsState extends State<IncomingFriendRequests> {
  static const _primaryColor = Color(0xFF1F5DA8);
  static const _accentColor = Color(0xFFB45309);

  final _auth = FirebaseAuth.instance;
  final _database = FirebaseDatabase.instance;
  final Set<String> _processingRequestUids = {};

  Future<void> _respondToRequest(
    User user,
    _IncomingFriendRequest request, {
    required bool accept,
  }) async {
    setState(() => _processingRequestUids.add(request.uid));
    try {
      final requestPath = 'friendRequests/${user.uid}/${request.uid}';
      if (accept) {
        final ownUsername = user.displayName?.trim().isNotEmpty == true
            ? user.displayName!.trim()
            : 'unknown';
        await _database.ref().update({
          'friends/${user.uid}/${request.uid}': {
            'username': request.username,
            'addedAt': ServerValue.timestamp,
          },
          'friends/${request.uid}/${user.uid}': {
            'username': ownUsername,
            'addedAt': ServerValue.timestamp,
          },
          requestPath: null,
        });
      } else {
        await _database.ref(requestPath).remove();
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              accept
                  ? 'You and ${request.username} are now friends.'
                  : 'Request from ${request.username} declined.',
            ),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not respond to friend request: $error'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _processingRequestUids.remove(request.uid));
      }
    }
  }

  List<_IncomingFriendRequest> _readRequests(Object? value, String ownUid) {
    if (value is! Map) return [];

    final requests = <_IncomingFriendRequest>[];
    for (final entry in value.entries) {
      if (entry.key is! String || entry.key == ownUid || entry.value is! Map) {
        continue;
      }

      final data = Map<Object?, Object?>.from(entry.value as Map);
      final username = data['username'];
      requests.add(
        _IncomingFriendRequest(
          uid: entry.key as String,
          username: username is String && username.isNotEmpty
              ? username
              : 'Unknown user',
        ),
      );
    }
    requests.sort((a, b) => a.username.compareTo(b.username));
    return requests;
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _auth.authStateChanges(),
      initialData: _auth.currentUser,
      builder: (context, userSnapshot) {
        final user = userSnapshot.data;
        if (user == null) return const SizedBox.shrink();

        return StreamBuilder<DatabaseEvent>(
          stream: _database.ref('friendRequests/${user.uid}').onValue,
          builder: (context, requestSnapshot) {
            if (requestSnapshot.hasError) {
              return const Padding(
                padding: EdgeInsets.only(top: 12),
                child: Text('Could not load incoming friend requests.'),
              );
            }

            final requests = _readRequests(
              requestSnapshot.data?.snapshot.value,
              user.uid,
            );
            if (requests.isEmpty) return const SizedBox.shrink();

            return Card(
              margin: const EdgeInsets.only(top: 12),
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: _accentColor, width: 2),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.notifications_active_outlined,
                          color: _accentColor,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Incoming friend requests',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  color: _accentColor,
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ),
                        CircleAvatar(
                          radius: 14,
                          backgroundColor: _primaryColor,
                          child: Text(
                            '${requests.length}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 220),
                      child: ListView(
                        shrinkWrap: true,
                        children: [
                          for (final request in requests)
                            _buildRequestRow(user, request),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildRequestRow(User user, _IncomingFriendRequest request) {
    final isProcessing = _processingRequestUids.contains(request.uid);
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8EE),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '${request.username} wants to be your friend.',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          TextButton(
            onPressed: isProcessing
                ? null
                : () => _respondToRequest(user, request, accept: false),
            child: const Text('Decline'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: _primaryColor,
              foregroundColor: Colors.white,
            ),
            onPressed: isProcessing
                ? null
                : () => _respondToRequest(user, request, accept: true),
            child: isProcessing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Accept'),
          ),
        ],
      ),
    );
  }
}

class _IncomingFriendRequest {
  const _IncomingFriendRequest({required this.uid, required this.username});

  final String uid;
  final String username;
}
