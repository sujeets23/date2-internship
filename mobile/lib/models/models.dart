class Date2User {
  final String id;
  final String username;
  final String firstName;
  final int? age;
  final String city;
  final String pronouns;
  final String bio;
  final String genderIdentity;
  final String sex;
  final List<String> discoveryPreferences;
  final String orientation;
  final bool showOrientation;
  final List<String> lookingFor;
  final String promptQuestion;
  final String promptAnswer;
  final List<String> interests;
  final List<String> photos;
  final String kycStatus;
  final int distanceMiles;

  // Private fields (present for current authenticated user)
  final String? email;
  final String? dateOfBirth;
  final int onboardingStep;
  final bool onboardingComplete;
  final bool emailVerified;
  final bool profileVisible;
  final bool notifyMatches;
  final bool notifyMessages;
  final int filterMinAge;
  final int filterMaxAge;
  final int filterMaxDistance;
  final List<String> filterInterests;
  final String subscriptionStatus;
  final String subscriptionPlan;
  final String? subscriptionExpiresAt;
  final bool hasActiveSubscription;

  const Date2User({
    required this.id,
    this.username = '',
    required this.firstName,
    this.age,
    required this.city,
    this.pronouns = '',
    this.bio = '',
    this.genderIdentity = '',
    this.sex = '',
    this.discoveryPreferences = const [],
    this.orientation = '',
    this.showOrientation = true,
    this.lookingFor = const [],
    this.promptQuestion = 'A perfect Sunday',
    this.promptAnswer = '',
    this.interests = const [],
    this.photos = const [],
    this.kycStatus = 'unverified',
    this.distanceMiles = 2,
    this.email,
    this.dateOfBirth,
    this.onboardingStep = 1,
    this.onboardingComplete = false,
    this.emailVerified = false,
    this.profileVisible = true,
    this.notifyMatches = true,
    this.notifyMessages = true,
    this.filterMinAge = 25,
    this.filterMaxAge = 35,
    this.filterMaxDistance = 15,
    this.filterInterests = const [],
    this.subscriptionStatus = 'none',
    this.subscriptionPlan = '',
    this.subscriptionExpiresAt,
    this.hasActiveSubscription = false,
  });

  factory Date2User.fromJson(Map<String, dynamic> json) {
    return Date2User(
      id: json['id'] as String,
      username: (json['username'] ?? '') as String,
      firstName: (json['firstName'] ?? '') as String,
      age: json['age'] as int?,
      city: (json['city'] ?? 'Brooklyn, NY') as String,
      pronouns: (json['pronouns'] ?? '') as String,
      bio: (json['bio'] ?? '') as String,
      genderIdentity: (json['genderIdentity'] ?? '') as String,
      sex: (json['sex'] ?? '') as String,
      discoveryPreferences: List<String>.from(json['discoveryPreferences'] ?? const []),
      orientation: (json['orientation'] ?? '') as String,
      showOrientation: (json['showOrientation'] ?? true) as bool,
      lookingFor: List<String>.from(json['lookingFor'] ?? const []),
      promptQuestion: (json['promptQuestion'] ?? 'A perfect Sunday') as String,
      promptAnswer: (json['promptAnswer'] ?? '') as String,
      interests: List<String>.from(json['interests'] ?? const []),
      photos: List<String>.from(json['photos'] ?? const []),
      kycStatus: (json['kycStatus'] ?? 'unverified') as String,
      distanceMiles: (json['distanceMiles'] ?? 2) as int,
      email: json['email'] as String?,
      dateOfBirth: json['dateOfBirth'] as String?,
      onboardingStep: (json['onboardingStep'] ?? 1) as int,
      onboardingComplete: (json['onboardingComplete'] ?? false) as bool,
      emailVerified: (json['emailVerified'] ?? false) as bool,
      profileVisible: (json['profileVisible'] ?? true) as bool,
      notifyMatches: (json['notifyMatches'] ?? true) as bool,
      notifyMessages: (json['notifyMessages'] ?? true) as bool,
      filterMinAge: (json['filterMinAge'] ?? 25) as int,
      filterMaxAge: (json['filterMaxAge'] ?? 35) as int,
      filterMaxDistance: (json['filterMaxDistance'] ?? 15) as int,
      filterInterests: List<String>.from(json['filterInterests'] ?? const []),
      subscriptionStatus: (json['subscriptionStatus'] ?? 'none') as String,
      subscriptionPlan: (json['subscriptionPlan'] ?? '') as String,
      subscriptionExpiresAt: json['subscriptionExpiresAt'] as String?,
      hasActiveSubscription: (json['hasActiveSubscription'] ?? false) as bool,
    );
  }

  String get primaryPhoto => photos.isNotEmpty ? photos.first : '';

  int get profileStrength {
    int score = 35;
    if (photos.length >= 2) {
      score += 25;
    } else if (photos.isNotEmpty) {
      score += 15;
    }
    if (interests.length >= 3) score += 20;
    if (promptAnswer.trim().isNotEmpty) score += 20;
    return score.clamp(0, 100);
  }
}

class ChatMessage {
  final String id;
  final String matchId;
  final String senderId;
  final String content;
  final String messageType;
  final Map<String, dynamic> metadata;
  final bool isVanish;
  final String? readAt;
  final String createdAt;

  const ChatMessage({
    required this.id,
    required this.matchId,
    required this.senderId,
    required this.content,
    this.messageType = 'text',
    this.metadata = const {},
    this.isVanish = false,
    this.readAt,
    required this.createdAt,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id'] as String,
      matchId: json['matchId'] as String,
      senderId: json['senderId'] as String,
      content: (json['content'] ?? '') as String,
      messageType: (json['messageType'] ?? 'text') as String,
      metadata: Map<String, dynamic>.from(json['metadata'] ?? const {}),
      isVanish: (json['isVanish'] ?? false) as bool,
      readAt: json['readAt'] as String?,
      createdAt: (json['createdAt'] ?? '') as String,
    );
  }
}

class ConversationSummary {
  final String matchId;
  final Date2User user;
  final bool vanishMode;
  final int unreadCount;
  final ChatMessage? lastMessage;

  const ConversationSummary({
    required this.matchId,
    required this.user,
    this.vanishMode = false,
    this.unreadCount = 0,
    this.lastMessage,
  });

  factory ConversationSummary.fromJson(Map<String, dynamic> json) {
    return ConversationSummary(
      matchId: json['matchId'] as String,
      user: Date2User.fromJson(json['user'] as Map<String, dynamic>),
      vanishMode: (json['vanishMode'] ?? false) as bool,
      unreadCount: (json['unreadCount'] ?? 0) as int,
      lastMessage: json['lastMessage'] != null
          ? ChatMessage.fromJson(json['lastMessage'] as Map<String, dynamic>)
          : null,
    );
  }
}

class AppNotification {
  final String id;
  final String type;
  final String title;
  final String body;
  final Map<String, dynamic> data;
  final bool isRead;
  final String createdAt;

  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    this.data = const {},
    this.isRead = false,
    required this.createdAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: json['id'] as String,
      type: (json['type'] ?? 'info') as String,
      title: (json['title'] ?? '') as String,
      body: (json['body'] ?? '') as String,
      data: Map<String, dynamic>.from(json['data'] ?? const {}),
      isRead: (json['isRead'] ?? false) as bool,
      createdAt: (json['createdAt'] ?? '') as String,
    );
  }
}
