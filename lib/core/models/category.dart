class Category {
  const Category({
    required this.id,
    required this.slug,
    required this.iconKey,
    required this.sortOrder,
  });

  final String id;
  final String slug;
  final String iconKey;
  final int sortOrder;

  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      id: json['id'] as String,
      slug: json['slug'] as String,
      iconKey: json['icon_key'] as String? ?? 'general',
      sortOrder: json['sort_order'] as int? ?? 0,
    );
  }
}
