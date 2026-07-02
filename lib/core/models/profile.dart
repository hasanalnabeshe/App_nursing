enum UserRole { student, moderator, admin }

UserRole userRoleFromString(String? value) => switch (value) {
  'admin' => UserRole.admin,
  'moderator' => UserRole.moderator,
  _ => UserRole.student,
};

class Profile {
  const Profile({
    required this.id,
    required this.displayName,
    this.username,
    this.avatarUrl,
    this.bio,
    this.university,
    this.studyYear,
    this.country,
    required this.locale,
    required this.role,
    required this.points,
    required this.level,
    required this.isBanned,
    this.banReason,
    required this.createdAt,
  });

  final String id;
  final String displayName;
  final String? username;
  final String? avatarUrl;
  final String? bio;
  final String? university;
  final int? studyYear;
  final String? country;
  final String locale;
  final UserRole role;
  final int points;
  final int level;
  final bool isBanned;
  final String? banReason;
  final DateTime createdAt;

  bool get isStaff => role == UserRole.admin || role == UserRole.moderator;

  factory Profile.fromJson(Map<String, dynamic> json) {
    return Profile(
      id: json['id'] as String,
      displayName: json['display_name'] as String? ?? '',
      username: json['username'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      bio: json['bio'] as String?,
      university: json['university'] as String?,
      studyYear: json['study_year'] as int?,
      country: json['country'] as String?,
      locale: json['locale'] as String? ?? 'de',
      role: userRoleFromString(json['role'] as String?),
      points: json['points'] as int? ?? 0,
      level: json['level'] as int? ?? 1,
      isBanned: json['is_banned'] as bool? ?? false,
      banReason: json['ban_reason'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Profile copyWith({
    String? displayName,
    String? username,
    String? avatarUrl,
    String? bio,
    String? university,
    int? studyYear,
    String? country,
    String? locale,
  }) {
    return Profile(
      id: id,
      displayName: displayName ?? this.displayName,
      username: username ?? this.username,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      bio: bio ?? this.bio,
      university: university ?? this.university,
      studyYear: studyYear ?? this.studyYear,
      country: country ?? this.country,
      locale: locale ?? this.locale,
      role: role,
      points: points,
      level: level,
      isBanned: isBanned,
      banReason: banReason,
      createdAt: createdAt,
    );
  }
}
