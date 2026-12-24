import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/repository.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/command_menu.dart';
import '../widgets/skeleton.dart';
import '../widgets/ui.dart';
import 'chat_screen.dart';

/// List of the signed-in user's chats, live from Supabase.
class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key, required this.state, required this.onOpenCommandMenu});

  final AppState state;
  final VoidCallback onOpenCommandMenu;

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  StreamSubscription<List<Conversation>>? _sub;
  List<Conversation> _chats = const [];
  final Map<String, Profile> _profiles = {};
  bool _firstLoad = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _listen();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  void _listen() {
    _sub?.cancel();
    setState(() {
      _firstLoad = true;
      _error = null;
    });
    _sub = widget.state.repo.watchConversations().listen(
      (list) {
        if (!mounted) return;
        setState(() {
          _chats = list;
          _firstLoad = false;
          _error = null;
        });
        _loadProfiles(list);
      },
      onError: (Object e) {
        if (!mounted) return;
        setState(() {
          _error = friendlyError(e);
          _firstLoad = false;
        });
      },
    );
  }

  Future<void> _loadProfiles(List<Conversation> list) async {
    final me = widget.state.userId;
    final missing = list
        .map((c) => c.otherUser(me))
        .where((id) => !_profiles.containsKey(id))
        .toSet()
        .toList();
    if (missing.isEmpty) return;
    try {
      final found = await widget.state.repo.fetchProfilesByIds(missing);
      if (!mounted) return;
      setState(() {
        for (final p in found) {
          _profiles[p.id] = p;
        }
      });
    } catch (_) {
      // Names show as "ZamGigs member" until the next update.
    }
  }

  void _open(Conversation chat) {
    final otherId = chat.otherUser(widget.state.userId);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChatScreen(
          state: widget.state,
          conversation: chat,
          other: _profiles[otherId],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 16, 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Messages', style: AppText.h1),
                    const SizedBox(height: 3),
                    Text(
                      widget.state.unreadCount > 0
                          ? '${widget.state.unreadCount} unread message${widget.state.unreadCount == 1 ? '' : 's'}'
                          : 'Chat with freelancers and clients. Messages arrive at once.',
                      style: AppText.small,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              CommandTrigger(onTap: widget.onOpenCommandMenu),
            ],
          ),
        ),
        Expanded(child: _buildBody()),
      ],
    );
  }

  Widget _buildBody() {
    if (_firstLoad) {
      return const TileListSkeleton(count: 5, avatarSize: 50);
    }
    if (_error != null) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded, size: 42, color: AppColors.textTertiary),
              const SizedBox(height: 12),
              const BalancedText('Messages could not load', style: AppText.h2, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              BalancedText(_error!, style: AppText.bodyMuted, textAlign: TextAlign.center),
              const SizedBox(height: 18),
              AppButton(label: 'Try again', icon: Icons.refresh_rounded, expand: false, onPressed: _listen),
            ],
          ),
        ),
      );
    }
    if (_chats.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.forum_outlined, size: 44, color: AppColors.textTertiary),
              const SizedBox(height: 14),
              const BalancedText('No messages yet', style: AppText.h2, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              const BalancedText(
                'Open a freelancer profile and tap Message. Your chats show here.',
                style: AppText.bodyMuted,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final side = ((constraints.maxWidth - 660) / 2).clamp(16.0, 400.0);
        return ListView.separated(
          padding: EdgeInsets.fromLTRB(side, 8, side, 28),
          itemCount: _chats.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final chat = _chats[index];
            final otherId = chat.otherUser(widget.state.userId);
            return _ChatRow(
              chat: chat,
              profile: _profiles[otherId],
              unread: widget.state.unreadByConversation[chat.id] ?? 0,
              onTap: () => _open(chat),
            );
          },
        );
      },
    );
  }
}

class _ChatRow extends StatelessWidget {
  const _ChatRow({required this.chat, required this.profile, required this.unread, required this.onTap});

  final Conversation chat;
  final Profile? profile;
  final int unread;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name = (profile?.fullName.isNotEmpty ?? false) ? profile!.fullName : 'ZamGigs member';
    final preview = chat.lastMessage.isEmpty ? 'No messages yet. Say hello.' : chat.lastMessage;
    return SquircleBox(
      radius: 20,
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Row(
        children: [
          UserAvatar(name: name, url: profile?.avatarUrl ?? '', size: 50),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(name, style: AppText.h3, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                    const SizedBox(width: 8),
                    Text(timeAgo(chat.lastMessageAt), style: AppText.small),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        preview,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: unread > 0
                            ? const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary)
                            : AppText.bodyMuted,
                      ),
                    ),
                    if (unread > 0) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: ShapeDecoration(color: AppColors.red, shape: Squircle.plain(Squircle.sm)),
                        child: Text(
                          unread > 99 ? '99+' : '$unread',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: AppColors.white,
                            fontFeatures: AppText.tnum,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
