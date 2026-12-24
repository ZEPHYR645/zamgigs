import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/repository.dart';
import '../models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../utils/ids.dart';
import '../widgets/motion.dart';
import '../widgets/skeleton.dart';
import '../widgets/ui.dart';

/// One chat between the signed-in user and another member.
/// Messages are sent optimistically: the bubble shows at once, then the live
/// stream confirms it. Each send carries an idempotency key so a retry is safe.
class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    required this.state,
    required this.conversation,
    this.other,
  });

  final AppState state;
  final Conversation conversation;
  final Profile? other;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  StreamSubscription<List<Message>>? _sub;
  List<Message> _messages = const [];
  final List<Message> _pending = [];
  final Map<String, Message> _delivered = {};
  final Set<String> _failedKeys = {};
  Profile? _other;
  bool _firstLoad = true;
  bool _marking = false;
  String? _error;

  String get _otherId => widget.conversation.otherUser(widget.state.userId);

  @override
  void initState() {
    super.initState();
    _other = widget.other;
    if (_other == null) _loadOther();
    _listen();
  }

  @override
  void dispose() {
    _sub?.cancel();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _loadOther() async {
    try {
      final p = await widget.state.repo.fetchProfile(_otherId);
      if (mounted && p != null) setState(() => _other = p);
    } catch (_) {
      // The chat still works without the profile details.
    }
  }

  void _listen() {
    _sub?.cancel();
    _error = null;
    _sub = widget.state.repo.watchMessages(widget.conversation.id).listen(
      (list) {
        if (!mounted) return;
        setState(() {
          _mergeServerMessages(list);
          _firstLoad = false;
          _error = null;
        });
        _scrollToBottom();
        _markRead();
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

  /// Merges the live list with messages we just saved but have not seen in a
  /// stream event yet. Pending bubbles with a matching key leave the queue.
  void _mergeServerMessages(List<Message> list) {
    final ids = list.map((m) => m.id).toSet();
    _delivered.removeWhere((id, _) => ids.contains(id));
    final merged = <Message>[...list, ..._delivered.values]
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    final keys = merged.map((m) => m.clientKey).whereType<String>().toSet();
    _pending.removeWhere((p) => p.clientKey != null && keys.contains(p.clientKey));
    _failedKeys.removeWhere(keys.contains);
    _messages = merged;
  }

  List<Message> get _visible {
    final serverKeys = _messages.map((m) => m.clientKey).whereType<String>().toSet();
    final pending = _pending.where((p) => p.clientKey == null || !serverKeys.contains(p.clientKey));
    return <Message>[..._messages, ...pending];
  }

  bool get _hasUnread {
    final me = widget.state.userId;
    return _messages.any((m) => m.senderId != me && m.readAt == null);
  }

  Future<void> _markRead() async {
    if (_marking || !_hasUnread) return;
    _marking = true;
    try {
      await widget.state.repo.markConversationRead(widget.conversation.id, widget.state.userId);
    } catch (_) {
      // A failed read receipt is not worth an error message.
    } finally {
      _marking = false;
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: AppMotion.standard,
        curve: AppMotion.enter,
      );
    });
  }

  /// Optimistic send: clear the field and show the bubble now. The network
  /// call runs in the background and can be retried with the same key.
  void _send() {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    _input.clear();
    final key = newIdempotencyKey();
    final draft = Message(
      id: 'local-$key',
      conversationId: widget.conversation.id,
      senderId: widget.state.userId,
      body: text,
      createdAt: DateTime.now(),
      clientKey: key,
    );
    setState(() {
      _pending.add(draft);
      _failedKeys.remove(key);
    });
    _scrollToBottom();
    unawaited(_deliver(draft, key));
  }

  Future<void> _deliver(Message draft, String key) async {
    try {
      final saved = await widget.state.repo.sendMessage(
        conversationId: widget.conversation.id,
        senderId: widget.state.userId,
        body: draft.body,
        clientKey: key,
      );
      if (!mounted) return;
      setState(() {
        if (saved != null) {
          _delivered[saved.id] = saved;
          _pending.removeWhere((p) => p.clientKey == key);
          _failedKeys.remove(key);
          _messages = <Message>[..._messages, saved]
            ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
        }
        // When saved is null, the key was already stored. The live stream
        // brings that row and clears the pending copy.
      });
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      setState(() => _failedKeys.add(key));
      showErrorToast(context, 'Message not sent. Tap it to try again.');
    }
  }

  void _retry(Message message) {
    final key = message.clientKey;
    if (key == null) return;
    if (_failedKeys.remove(key)) setState(() {});
    unawaited(_deliver(message, key));
  }

  @override
  Widget build(BuildContext context) {
    final other = _other;
    final name = (other?.fullName.isNotEmpty ?? false) ? other!.fullName : 'ZamGigs member';
    final subtitle = other == null
        ? ''
        : other.isFreelancer
            ? (other.category.isNotEmpty ? other.category : 'Freelancer')
            : 'Client';

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 12, 6),
              child: Row(
                children: [
                  _SquareIconButton(icon: Icons.arrow_back_rounded, tooltip: 'Back', onTap: () => Navigator.of(context).pop()),
                  const SizedBox(width: 8),
                  UserAvatar(name: name, url: other?.avatarUrl ?? '', size: 40),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, style: AppText.h3, maxLines: 1, overflow: TextOverflow.ellipsis),
                        if (subtitle.isNotEmpty) Text(subtitle, style: AppText.small, maxLines: 1, overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(child: _buildBody(name)),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: AppTextField(
                      controller: _input,
                      hint: _error != null ? 'Messages are not ready yet' : 'Write a message...',
                      maxLines: 4,
                      minLines: 1,
                      maxLength: 4000,
                      enabled: _error == null,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _SendButton(enabled: _input.text.trim().isNotEmpty && _error == null, onTap: _send),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(String name) {
    if (_firstLoad && _pending.isEmpty) {
      return const ChatSkeleton();
    }
    if (_error != null) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.chat_bubble_outline_rounded, size: 42, color: AppColors.textTertiary),
              const SizedBox(height: 12),
              const BalancedText('Chat is not ready', style: AppText.h2, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              BalancedText(_error!, style: AppText.bodyMuted, textAlign: TextAlign.center),
              const SizedBox(height: 18),
              AppButton(label: 'Try again', icon: Icons.refresh_rounded, expand: false, onPressed: _listen),
            ],
          ),
        ),
      );
    }
    final visible = _visible;
    if (visible.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.waving_hand_outlined, size: 40, color: AppColors.textTertiary),
              const SizedBox(height: 12),
              BalancedText('Say hello to $name', style: AppText.h2, textAlign: TextAlign.center),
              const SizedBox(height: 6),
              const BalancedText(
                'Ask about their work, price or time. Your messages show here at once.',
                style: AppText.bodyMuted,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    final me = widget.state.userId;
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = ((constraints.maxWidth - 720) / 2).clamp(10.0, 400.0);
        return ListView.builder(
          controller: _scroll,
          padding: EdgeInsets.fromLTRB(side, 14, side, 14),
          itemCount: visible.length,
          itemBuilder: (context, index) {
            final m = visible[index];
            final mine = m.senderId == me;
            final prev = index == 0 ? null : visible[index - 1];
            final next = index == visible.length - 1 ? null : visible[index + 1];
            final showDay = prev == null || !_sameDay(prev.createdAt, m.createdAt);
            final isLastOfGroup = next == null || next.senderId != m.senderId || !_sameDay(next.createdAt, m.createdAt);
            final key = m.clientKey;
            final isLocal = m.id.startsWith('local-');
            final failed = mine && key != null && _failedKeys.contains(key);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (showDay) _DayLabel(date: m.createdAt),
                _MessageBubble(
                  key: ValueKey(m.id),
                  message: m,
                  mine: mine,
                  showTime: isLastOfGroup,
                  sending: mine && isLocal && !failed,
                  failed: failed,
                  onRetry: failed ? () => _retry(m) : null,
                ),
              ],
            );
          },
        );
      },
    );
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    super.key,
    required this.message,
    required this.mine,
    required this.showTime,
    this.sending = false,
    this.failed = false,
    this.onRetry,
  });

  final Message message;
  final bool mine;
  final bool showTime;
  final bool sending;
  final bool failed;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final fg = mine ? AppColors.white : AppColors.textPrimary;
    final time = message.readAt != null && mine ? 'Read' : _hourMinute(message.createdAt);

    Widget status = const SizedBox.shrink();
    if (showTime || sending || failed) {
      if (failed) {
        status = const Text(
          'Not sent · Tap to retry',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.redLight,
            fontFeatures: AppText.tnum,
          ),
        );
      } else if (sending) {
        status = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 9,
              height: 9,
              child: CircularProgressIndicator(strokeWidth: 1.4, color: AppColors.textTertiary),
            ),
            const SizedBox(width: 5),
            Text('Sending...', style: AppText.small.copyWith(fontSize: 11)),
          ],
        );
      } else {
        status = Text(time, style: AppText.small.copyWith(fontSize: 11));
      }
    }

    Widget content = Column(
      crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: ShapeDecoration(
            color: mine ? (failed ? AppColors.redDark.withValues(alpha: 0.6) : AppColors.redDark) : AppColors.surface2,
            shape: Squircle.of(
              16,
              borderColor: mine ? AppColors.redDark : AppColors.border,
              borderWidth: mine ? 0 : 1,
            ),
          ),
          child: Text(
            message.body,
            style: TextStyle(fontSize: 15, height: 1.35, color: fg, fontFeatures: AppText.tnum),
          ),
        ),
        if (showTime || sending || failed)
          Padding(
            padding: const EdgeInsets.only(top: 3, left: 4, right: 4),
            child: status,
          ),
        const SizedBox(height: 4),
      ],
    );

    if (failed && onRetry != null) {
      content = Semantics(
        button: true,
        label: 'Message not sent. Tap to try again.',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onRetry,
          child: content,
        ),
      );
    }

    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.78),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 3),
          child: content,
        ),
      ),
    );
  }

  static String _hourMinute(DateTime d) {
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final m = d.minute.toString().padLeft(2, '0');
    return '$h:$m ${d.hour < 12 ? 'AM' : 'PM'}';
  }
}

class _DayLabel extends StatelessWidget {
  const _DayLabel({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = date.year == now.year && date.month == now.month && date.day == now.day;
    final yesterday = date.year == now.year && date.month == now.month && date.day == now.day - 1;
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final label = today ? 'Today' : yesterday ? 'Yesterday' : '${date.day} ${months[date.month - 1]} ${date.year}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: ShapeDecoration(
            color: AppColors.surface2,
            shape: Squircle.plain(Squircle.sm),
          ),
          child: Text(label, style: AppText.small),
        ),
      ),
    );
  }
}

class _SendButton extends StatelessWidget {
  const _SendButton({required this.enabled, required this.onTap});

  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      enabled: enabled,
      child: Opacity(
        opacity: enabled ? 1 : 0.55,
        child: Semantics(
          button: true,
          enabled: enabled,
          label: 'Send message',
          child: Material(
            color: AppColors.red,
            shape: Squircle.of(Squircle.md),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: enabled ? onTap : null,
              child: const SizedBox(
                width: 48,
                height: 48,
                child: Center(
                  child: Icon(Icons.send_rounded, size: 20, color: AppColors.white),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SquareIconButton extends StatelessWidget {
  const _SquareIconButton({required this.icon, required this.onTap, this.tooltip});

  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    return HitSlop(
      tooltip: tooltip,
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: ShapeDecoration(
          color: AppColors.surface2,
          shape: Squircle.of(Squircle.sm),
        ),
        child: Icon(icon, size: 20, color: AppColors.textPrimary),
      ),
    );
  }
}
