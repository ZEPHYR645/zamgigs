class Profile {
  const Profile({
    required this.id,
    required this.role,
    required this.fullName,
    required this.bio,
    required this.category,
    required this.portfolioUrl,
    required this.avatarUrl,
    required this.createdAt,
  });

  final String id;
  final String role;
  final String fullName;
  final String bio;
  final String category;
  final String portfolioUrl;
  final String avatarUrl;
  final DateTime createdAt;

  bool get isFreelancer => role == 'freelancer';
  bool get isClient => role == 'client';

  factory Profile.fromMap(Map<String, dynamic> map) {
    return Profile(
      id: map['id'] as String? ?? '',
      role: map['role'] as String? ?? 'client',
      fullName: map['full_name'] as String? ?? '',
      bio: map['bio'] as String? ?? '',
      category: map['category'] as String? ?? '',
      portfolioUrl: map['portfolio_url'] as String? ?? '',
      avatarUrl: map['avatar_url'] as String? ?? '',
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
    );
  }
}

class Conversation {
  const Conversation({
    required this.id,
    required this.userA,
    required this.userB,
    required this.lastMessage,
    required this.lastMessageAt,
  });

  final String id;
  final String userA;
  final String userB;
  final String lastMessage;
  final DateTime lastMessageAt;

  String otherUser(String me) => userA == me ? userB : userA;

  factory Conversation.fromMap(Map<String, dynamic> map) {
    return Conversation(
      id: map['id'] as String? ?? '',
      userA: map['user_a'] as String? ?? '',
      userB: map['user_b'] as String? ?? '',
      lastMessage: map['last_message'] as String? ?? '',
      lastMessageAt:
          DateTime.tryParse(map['last_message_at'] as String? ?? '')?.toLocal() ?? DateTime.now(),
    );
  }
}

class Message {
  const Message({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.body,
    required this.createdAt,
    this.readAt,
    this.clientKey,
  });

  final String id;
  final String conversationId;
  final String senderId;
  final String body;
  final DateTime createdAt;
  final DateTime? readAt;

  /// Key made by the sender for safe retries. Null for older messages.
  final String? clientKey;

  factory Message.fromMap(Map<String, dynamic> map) {
    return Message(
      id: map['id'] as String? ?? '',
      conversationId: map['conversation_id'] as String? ?? '',
      senderId: map['sender_id'] as String? ?? '',
      body: map['body'] as String? ?? '',
      createdAt:
          DateTime.tryParse(map['created_at'] as String? ?? '')?.toLocal() ?? DateTime.now(),
      readAt: DateTime.tryParse(map['read_at'] as String? ?? '')?.toLocal(),
      clientKey: map['client_key'] as String?,
    );
  }
}

/// Reads a count from an embedded table, for example `post_likes(count)`.
int _embeddedCount(Object? raw) {
  if (raw is List && raw.isNotEmpty && raw.first is Map) {
    final value = (raw.first as Map)['count'];
    if (value is int) return value;
  }
  if (raw is Map) {
    final value = raw['count'];
    if (value is int) return value;
  }
  return 0;
}

Profile? _embeddedProfile(Object? raw) {
  if (raw is Map<String, dynamic>) return Profile.fromMap(raw);
  if (raw is List && raw.isNotEmpty && raw.first is Map<String, dynamic>) {
    return Profile.fromMap(raw.first as Map<String, dynamic>);
  }
  return null;
}

class WorkPost {
  const WorkPost({
    required this.id,
    required this.authorId,
    required this.title,
    required this.description,
    required this.imageUrl,
    this.imageBlurhash = '',
    required this.category,
    required this.createdAt,
    this.author,
    this.likeCount = 0,
    this.commentCount = 0,
    this.likedByMe = false,
    this.savedByMe = false,
  });

  final String id;
  final String authorId;
  final String title;
  final String description;
  final String imageUrl;

  /// BlurHash placeholder for the photo. Empty for older posts.
  final String imageBlurhash;
  final String category;
  final DateTime createdAt;
  final Profile? author;
  final int likeCount;
  final int commentCount;
  final bool likedByMe;
  final bool savedByMe;

  WorkPost copyWith({
    int? likeCount,
    int? commentCount,
    bool? likedByMe,
    bool? savedByMe,
  }) {
    return WorkPost(
      id: id,
      authorId: authorId,
      title: title,
      description: description,
      imageUrl: imageUrl,
      imageBlurhash: imageBlurhash,
      category: category,
      createdAt: createdAt,
      author: author,
      likeCount: likeCount ?? this.likeCount,
      commentCount: commentCount ?? this.commentCount,
      likedByMe: likedByMe ?? this.likedByMe,
      savedByMe: savedByMe ?? this.savedByMe,
    );
  }

  factory WorkPost.fromMap(Map<String, dynamic> map) {
    return WorkPost(
      id: map['id'] as String? ?? '',
      authorId: map['author_id'] as String? ?? '',
      title: map['title'] as String? ?? '',
      description: map['description'] as String? ?? '',
      imageUrl: map['image_url'] as String? ?? '',
      imageBlurhash: map['image_blurhash'] as String? ?? '',
      category: map['category'] as String? ?? '',
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
      author: _embeddedProfile(map['author']),
      likeCount: _embeddedCount(map['post_likes']),
      commentCount: _embeddedCount(map['post_comments']),
    );
  }
}

/// One comment under a work post.
class PostComment {
  const PostComment({
    required this.id,
    required this.postId,
    required this.authorId,
    required this.body,
    required this.createdAt,
    this.author,
  });

  final String id;
  final String postId;
  final String authorId;
  final String body;
  final DateTime createdAt;
  final Profile? author;

  factory PostComment.fromMap(Map<String, dynamic> map) {
    return PostComment(
      id: map['id'] as String? ?? '',
      postId: map['post_id'] as String? ?? '',
      authorId: map['author_id'] as String? ?? '',
      body: map['body'] as String? ?? '',
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
      author: _embeddedProfile(map['author']),
    );
  }
}

/// A client sends another client to a freelancer.
class Referral {
  const Referral({
    required this.id,
    required this.freelancerId,
    required this.referrerId,
    required this.referredId,
    required this.note,
    required this.createdAt,
    this.referrer,
    this.referred,
  });

  final String id;
  final String freelancerId;
  final String referrerId;
  final String referredId;
  final String note;
  final DateTime createdAt;

  /// The client who made the referral.
  final Profile? referrer;

  /// The other client who was sent to the freelancer.
  final Profile? referred;

  factory Referral.fromMap(Map<String, dynamic> map) {
    return Referral(
      id: map['id'] as String? ?? '',
      freelancerId: map['freelancer_id'] as String? ?? '',
      referrerId: map['referrer_id'] as String? ?? '',
      referredId: map['referred_id'] as String? ?? '',
      note: map['note'] as String? ?? '',
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
      referrer: _embeddedProfile(map['referrer']),
      referred: _embeddedProfile(map['referred']),
    );
  }
}

/// Work a client needs done. It has a category chosen by the client.
class JobPost {
  const JobPost({
    required this.id,
    required this.clientId,
    required this.title,
    required this.description,
    required this.category,
    required this.createdAt,
    this.client,
  });

  final String id;
  final String clientId;
  final String title;
  final String description;
  final String category;
  final DateTime createdAt;
  final Profile? client;

  factory JobPost.fromMap(Map<String, dynamic> map) {
    return JobPost(
      id: map['id'] as String? ?? '',
      clientId: map['client_id'] as String? ?? '',
      title: map['title'] as String? ?? '',
      description: map['description'] as String? ?? '',
      category: map['category'] as String? ?? '',
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
      client: _embeddedProfile(map['client']),
    );
  }
}
