import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/repository.dart';
import '../models.dart';

/// Signed-in state shared by all screens.
class AppState extends ChangeNotifier {
  AppState(this.db, this.session) : repo = Repo(db) {
    _watchMessages();
  }

  final SupabaseClient db;
  final Session session;
  final Repo repo;

  Profile? profile;
  bool loading = true;
  String? error;
  List<String> categories = const [];

  /// Unread incoming messages, in total and per chat.
  int unreadCount = 0;
  final Map<String, int> unreadByConversation = {};
  StreamSubscription<List<Message>>? _messagesSub;
  bool _disposed = false;

  String get userId => session.user.id;
  String get email => session.user.email ?? '';
  bool get isFreelancer => profile?.isFreelancer ?? false;

  void _watchMessages() {
    _messagesSub?.cancel();
    _messagesSub = repo.watchMyMessages().listen(
      (messages) {
        if (_disposed) return;
        unreadByConversation.clear();
        for (final m in messages) {
          if (m.senderId != userId && m.readAt == null) {
            unreadByConversation[m.conversationId] = (unreadByConversation[m.conversationId] ?? 0) + 1;
          }
        }
        unreadCount = unreadByConversation.values.fold<int>(0, (sum, n) => sum + n);
        notifyListeners();
      },
      onError: (_) {
        // Chat tables may not exist yet. The rest of the app still works.
      },
    );
  }

  @override
  void dispose() {
    _disposed = true;
    _messagesSub?.cancel();
    super.dispose();
  }

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      var me = await repo.fetchProfile(userId);
      if (me == null) {
        // Profile trigger did not run (for example, the SQL was added later).
        // Create the row from sign-up data.
        final meta = session.user.userMetadata ?? const {};
        final role = meta['role'] == 'freelancer' ? 'freelancer' : 'client';
        final fullName = (meta['full_name'] as String?) ?? '';
        await db.from('profiles').upsert({
          'id': userId,
          'role': role,
          'full_name': fullName,
        });
        me = await repo.fetchProfile(userId);
      }
      profile = me;
      await _loadCategories();
    } catch (e) {
      error = friendlyError(e);
    }
    loading = false;
    notifyListeners();
  }

  Future<void> _loadCategories() async {
    try {
      categories = await repo.fetchCategories();
    } catch (_) {
      categories = const [];
    }
  }

  Future<void> refreshProfile() async {
    try {
      profile = await repo.fetchProfile(userId);
      notifyListeners();
    } catch (_) {
      // Keep the old profile if the refresh fails.
    }
  }

  /// Updates details. Creates the category row first when the freelancer typed a new one.
  Future<void> saveDetails({
    required String fullName,
    required String bio,
    required String category,
    required String portfolioUrl,
  }) async {
    if (isFreelancer && category.trim().isNotEmpty) {
      try {
        await repo.ensureCategory(category, userId);
      } catch (_) {
        // A duplicate or a policy error must not block saving the profile.
      }
    }
    profile = await repo.updateProfile(
      userId,
      fullName: fullName,
      bio: bio,
      category: isFreelancer ? category : '',
      portfolioUrl: portfolioUrl,
    );
    await _loadCategories();
    notifyListeners();
  }

  /// Puts back an older profile picture URL, for example after Undo.
  Future<void> restoreAvatar(String avatarUrl) async {
    profile = await repo.updateProfile(
      userId,
      fullName: profile?.fullName ?? '',
      bio: profile?.bio ?? '',
      category: profile?.category ?? '',
      portfolioUrl: profile?.portfolioUrl ?? '',
      avatarUrl: avatarUrl,
    );
    notifyListeners();
  }

  Future<void> saveAvatar(Uint8List bytes, String contentType) async {
    final url = await repo.uploadAvatar(userId: userId, bytes: bytes, contentType: contentType);
    profile = await repo.updateProfile(
      userId,
      fullName: profile?.fullName ?? '',
      bio: profile?.bio ?? '',
      category: profile?.category ?? '',
      portfolioUrl: profile?.portfolioUrl ?? '',
      avatarUrl: url,
    );
    notifyListeners();
  }
}
