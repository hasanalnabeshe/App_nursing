class AppBadge {
  const AppBadge({
    required this.id,
    required this.key,
    required this.iconKey,
    this.pointsThreshold,
    this.awardedAt,
  });

  final String id;
  final String key;
  final String iconKey;
  final int? pointsThreshold;
  final DateTime? awardedAt;

  factory AppBadge.fromJson(Map<String, dynamic> json) {
    return AppBadge(
      id: json['id'] as String,
      key: json['key'] as String,
      iconKey: json['icon_key'] as String? ?? 'badge',
      pointsThreshold: json['points_threshold'] as int?,
      awardedAt: json['awarded_at'] != null
          ? DateTime.parse(json['awarded_at'] as String)
          : null,
    );
  }
}
