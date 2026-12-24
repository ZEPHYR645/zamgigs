import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models.dart';

/// All database and storage calls live here, so Android and web use the same data layer.
class Repo {
  Repo(this.db);

  final SupabaseClient db;

  static const int pageSize = 8;

  // ---------- Profiles ----------

  Future<Profile?> fetchProfile(String id) async {
    final row = await db.from('profiles').select().eq('id', id).maybeSingle();
    return row == null ? null : Profile.fromMap(row);
  }

  Future<Profile> updateProfile(
    String id, {
    required String fullName,
    required String bio,
    required String category,
    required String portfolioUrl,
    String? avatarUrl,
  }) async {
    final values = <String, dynamic>{
      'full_name': fullName.trim(),
      'bio': bio.trim(),
      'category': category.trim(),
      'portfolio_url': portfolioUrl.trim(),
    };
    if (avatarUrl != null) values['avatar_url'] = avatarUrl;
    final row = await db
        .from('profiles')
        .update(values)
        .eq('id', id)
        .select()
        .single();
    return Profile.fromMap(row);
  }

  // ---------- Categories ----------

  Future<List<String>> fetchCategories() async {
    final rows = await db.from('categories').select('name').order('name');
    return (rows as List).map((r) => (r as Map<String, dynamic>)['name'] as String).toList();
  }

  /// Saves a freelancer-defined category. Returns the cleaned name.
  Future<void> ensureCategory(String name, String userId) async {
    final clean = name.trim();
    if (clean.isEmpty) return;
    await db.from('categories').upsert(
      {'name': clean, 'created_by': userId},
      onConflict: 'name',
      ignoreDuplicates: true,
    );
  }

  // ---------- Freelancer search ----------

  static String _cleanQuery(String raw) =>
      raw.replaceAll(RegExp(r'[,()*%\\"]'), ' ').trim();

  Future<List<Profile>> searchFreelancers({String query = '', String? category}) async {
    var request = db.from('profiles').select().eq('role', 'freelancer');
    final q = _cleanQuery(query);
    if (q.isNotEmpty) {
      request = request.or('full_name.ilike.%$q%,bio.ilike.%$q%,category.ilike.%$q%');
    }
    if (category != null && category.isNotEmpty) {
      request = request.eq('category', category);
    }
    final rows = await request.order('created_at', ascending: false).limit(60);
    return (rows as List).map((r) => Profile.fromMap(r as Map<String, dynamic>)).toList();
  }

  // ---------- Work posts (feed) ----------

  // Name the author link explicitly: likes, comments and saves also link posts
  // and profiles, so the database needs to know which link to use.
  static const _postSelect =
      '*, author:profiles!posts_author_id_fkey(*), post_likes(count), post_comments(count)';

  Future<List<WorkPost>> fetchPosts({required int from, int limit = pageSize, String? viewerId}) async {
    final rows = await db
        .from('posts')
        .select(_postSelect)
        .order('created_at', ascending: false)
        .range(from, from + limit - 1);
    final posts = (rows as List).map((r) => WorkPost.fromMap(r as Map<String, dynamic>)).toList();
    return decoratePosts(posts, viewerId);
  }

  Future<List<WorkPost>> fetchPostsByAuthor(String authorId, {String? viewerId}) async {
    final rows = await db
        .from('posts')
        .select(_postSelect)
        .eq('author_id', authorId)
        .order('created_at', ascending: false)
        .limit(50);
    final posts = (rows as List).map((r) => WorkPost.fromMap(r as Map<String, dynamic>)).toList();
    return decoratePosts(posts, viewerId);
  }

  /// Adds the viewer's like and save state to a list of posts.
  Future<List<WorkPost>> decoratePosts(List<WorkPost> posts, String? viewerId) async {
    if (posts.isEmpty || viewerId == null || viewerId.isEmpty) return posts;
    final ids = posts.map((p) => p.id).toList();
    try {
      final likedRows = await db
          .from('post_likes')
          .select('post_id')
          .eq('user_id', viewerId)
          .inFilter('post_id', ids);
      final savedRows = await db
          .from('saved_posts')
          .select('post_id')
          .eq('user_id', viewerId)
          .inFilter('post_id', ids);
      final liked = (likedRows as List)
          .map((r) => (r as Map<String, dynamic>)['post_id'] as String)
          .toSet();
      final saved = (savedRows as List)
          .map((r) => (r as Map<String, dynamic>)['post_id'] as String)
          .toSet();
      return posts
          .map((p) => p.copyWith(
                likedByMe: liked.contains(p.id),
                savedByMe: saved.contains(p.id),
              ))
          .toList();
    } catch (_) {
      // If the social tables are not ready, the feed still shows the posts.
      return posts;
    }
  }

  // ---------- Likes, comments and saves ----------

  Future<void> setPostLike(String postId, String userId, bool liked) async {
    if (liked) {
      await db.from('post_likes').upsert(
        {'post_id': postId, 'user_id': userId},
        onConflict: 'post_id,user_id',
        ignoreDuplicates: true,
      );
    } else {
      await db.from('post_likes').delete().eq('post_id', postId).eq('user_id', userId);
    }
  }

  Future<List<PostComment>> fetchComments(String postId) async {
    final rows = await db
        .from('post_comments')
        .select('*, author:profiles!post_comments_author_id_fkey(*)')
        .eq('post_id', postId)
        .order('created_at', ascending: true)
        .limit(200);
    return (rows as List).map((r) => PostComment.fromMap(r as Map<String, dynamic>)).toList();
  }

  Future<PostComment> addComment({
    required String postId,
    required String authorId,
    required String body,
  }) async {
    final row = await db
        .from('post_comments')
        .insert({'post_id': postId, 'author_id': authorId, 'body': body.trim()})
        .select()
        .single();
    Profile? author;
    try {
      author = await fetchProfile(authorId);
    } catch (_) {
      // The comment still shows without the author details.
    }
    return PostComment.fromMap({...row, 'author': ?author});
  }

  Future<void> setPostSaved(String userId, String postId, bool saved) async {
    if (saved) {
      await db.from('saved_posts').upsert(
        {'user_id': userId, 'post_id': postId},
        onConflict: 'user_id,post_id',
        ignoreDuplicates: true,
      );
    } else {
      await db.from('saved_posts').delete().eq('user_id', userId).eq('post_id', postId);
    }
  }

  Future<List<WorkPost>> fetchSavedPosts(String userId) async {
    final rows = await db
        .from('saved_posts')
        .select('post:posts($_postSelect)')
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .limit(100);
    final posts = <WorkPost>[];
    for (final row in rows as List) {
      final map = (row as Map<String, dynamic>)['post'];
      if (map is Map<String, dynamic>) posts.add(WorkPost.fromMap(map));
    }
    return posts.map((p) => p.copyWith(savedByMe: true)).toList();
  }

  // ---------- Client referrals ----------

  Future<List<Profile>> fetchClients({required String excludeId, String query = ''}) async {
    var request = db.from('profiles').select().eq('role', 'client');
    if (excludeId.isNotEmpty) request = request.neq('id', excludeId);
    final q = _cleanQuery(query);
    if (q.isNotEmpty) request = request.ilike('full_name', '%$q%');
    final rows = await request.order('full_name').limit(60);
    return (rows as List).map((r) => Profile.fromMap(r as Map<String, dynamic>)).toList();
  }

  Future<void> createReferral({
    required String freelancerId,
    required String referrerId,
    required String referredId,
    String note = '',
  }) async {
    await db.from('referrals').insert({
      'freelancer_id': freelancerId,
      'referrer_id': referrerId,
      'referred_id': referredId,
      'note': note.trim(),
    });
  }

  Future<List<Referral>> fetchReferralsForFreelancer(String freelancerId) async {
    final rows = await db
        .from('referrals')
        .select('*, referrer:profiles!referrals_referrer_fk(*), referred:profiles!referrals_referred_fk(*)')
        .eq('freelancer_id', freelancerId)
        .order('created_at', ascending: false)
        .limit(100);
    return (rows as List).map((r) => Referral.fromMap(r as Map<String, dynamic>)).toList();
  }

  // ---------- Client job posts ----------

  Future<String> createJobPost({
    required String clientId,
    required String title,
    required String description,
    required String category,
  }) async {
    final row = await db
        .from('job_posts')
        .insert({
          'client_id': clientId,
          'title': title.trim(),
          'description': description.trim(),
          'category': category.trim(),
        })
        .select('id')
        .single();
    return row['id'] as String;
  }

  Future<void> deleteJobPost(String id) async {
    await db.from('job_posts').delete().eq('id', id);
  }

  Future<List<JobPost>> fetchJobPostsForCategory(String category, {int limit = 10}) async {
    final rows = await db
        .from('job_posts')
        .select('*, client:profiles(*)')
        .eq('category', category)
        .order('created_at', ascending: false)
        .limit(limit);
    return (rows as List).map((r) => JobPost.fromMap(r as Map<String, dynamic>)).toList();
  }

  Future<List<JobPost>> fetchMyJobPosts(String clientId) async {
    final rows = await db
        .from('job_posts')
        .select('*, client:profiles(*)')
        .eq('client_id', clientId)
        .order('created_at', ascending: false)
        .limit(100);
    return (rows as List).map((r) => JobPost.fromMap(r as Map<String, dynamic>)).toList();
  }

  /// Creates a post and returns its id. The id lets the user undo a post.
  Future<String> createPost({
    required String authorId,
    required String title,
    required String description,
    required String category,
    Uint8List? imageBytes,
    String? imageContentType,
    String imageBlurhash = '',
  }) async {
    var imageUrl = '';
    if (imageBytes != null && imageBytes.isNotEmpty) {
      imageUrl = await _uploadImage(
        bucket: 'works',
        userId: authorId,
        bytes: imageBytes,
        contentType: imageContentType,
      );
    }
    final row = await db
        .from('posts')
        .insert({
          'author_id': authorId,
          'title': title.trim(),
          'description': description.trim(),
          'category': category.trim(),
          'image_url': imageUrl,
          'image_blurhash': imageBlurhash,
        })
        .select('id')
        .single();
    return row['id'] as String;
  }

  Future<void> deletePost(String id) async {
    await db.from('posts').delete().eq('id', id);
  }

  // ---------- Messaging ----------

  Future<List<Profile>> fetchProfilesByIds(List<String> ids) async {
    if (ids.isEmpty) return const [];
    final rows = await db.from('profiles').select().inFilter('id', ids);
    return (rows as List).map((r) => Profile.fromMap(r as Map<String, dynamic>)).toList();
  }

  /// Finds the chat between two members, or creates it.
  Future<Conversation> startConversation(String me, String other) async {
    final a = me.compareTo(other) <= 0 ? me : other;
    final b = me.compareTo(other) <= 0 ? other : me;
    final existing = await db
        .from('conversations')
        .select()
        .eq('user_a', a)
        .eq('user_b', b)
        .maybeSingle();
    if (existing != null) return Conversation.fromMap(existing);
    final row = await db
        .from('conversations')
        .insert({'user_a': a, 'user_b': b})
        .select()
        .single();
    return Conversation.fromMap(row);
  }

  /// Live list of my chats, newest message first.
  Stream<List<Conversation>> watchConversations() {
    return db
        .from('conversations')
        .stream(primaryKey: ['id'])
        .order('last_message_at', ascending: false)
        .map((rows) => rows.map(Conversation.fromMap).toList());
  }

  /// Live messages of one chat, oldest first.
  Stream<List<Message>> watchMessages(String conversationId) {
    return db
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('conversation_id', conversationId)
        .order('created_at', ascending: true)
        .map((rows) => rows.map(Message.fromMap).toList());
  }

  /// Live messages the signed-in user can see (all of their chats).
  Stream<List<Message>> watchMyMessages() {
    return db
        .from('messages')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: true)
        .map((rows) => rows.map(Message.fromMap).toList());
  }

  /// Sends a message. The [clientKey] is an idempotency key: a retry with the
  /// same key does not make a second message. Returns the saved message when
  /// the database returns it, or null when the same key was already saved.
  Future<Message?> sendMessage({
    required String conversationId,
    required String senderId,
    required String body,
    String? clientKey,
  }) async {
    final values = <String, dynamic>{
      'conversation_id': conversationId,
      'sender_id': senderId,
      'body': body.trim(),
      'client_key': ?clientKey,
    };
    final row = clientKey == null
        ? await db.from('messages').insert(values).select().maybeSingle()
        : await db
            .from('messages')
            .upsert(
              values,
              onConflict: 'sender_id,client_key',
              ignoreDuplicates: true,
            )
            .select()
            .maybeSingle();
    return row == null ? null : Message.fromMap(row);
  }

  /// Marks every incoming message in a chat as read.
  Future<void> markConversationRead(String conversationId, String me) async {
    await db
        .from('messages')
        .update({'read_at': DateTime.now().toUtc().toIso8601String()})
        .eq('conversation_id', conversationId)
        .neq('sender_id', me)
        .filter('read_at', 'is', null);
  }

  // ---------- Storage ----------

  Future<String> uploadAvatar({
    required String userId,
    required Uint8List bytes,
    String? contentType,
  }) {
    return _uploadImage(
      bucket: 'avatars',
      userId: userId,
      bytes: bytes,
      contentType: contentType,
    );
  }

  Future<String> _uploadImage({
    required String bucket,
    required String userId,
    required Uint8List bytes,
    String? contentType,
  }) async {
    final ext = (contentType ?? 'image/jpeg').split('/').last == 'png' ? 'png' : 'jpg';
    final path = '$userId/${DateTime.now().millisecondsSinceEpoch}.$ext';
    await db.storage.from(bucket).uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(
            contentType: contentType ?? 'image/jpeg',
            upsert: true,
          ),
        );
    return db.storage.from(bucket).getPublicUrl(path);
  }
}

/// Turns common errors into short, readable messages.
String friendlyError(Object error) {
  if (error is AuthException) {
    final msg = error.message.toLowerCase();
    if (msg.contains('invalid login')) return 'Wrong email or password.';
    if (msg.contains('already registered') || msg.contains('already exists')) {
      return 'This email already has an account. Sign in instead.';
    }
    if (msg.contains('password')) return 'Password must be at least 6 characters.';
    return error.message;
  }
  if (error is PostgrestException) {
    if (error.code == '42P01' || error.code == 'PGRST205') {
      return 'The database tables are missing. Run the SQL files in supabase/migrations in Supabase.';
    }
    if (error.code == '23505') return 'That already exists.';
    return error.message;
  }
  if (error is StorageException) return error.message;
  return error.toString();
}
