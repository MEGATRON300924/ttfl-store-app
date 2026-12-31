class StoreCategory {
  const StoreCategory({required this.id, required this.name, required this.slug, this.icon});
  final String id, name, slug;
  final String? icon;
  factory StoreCategory.fromJson(Map<String, dynamic> json) => StoreCategory(
    id: json['id']?.toString() ?? '',
    name: json['name']?.toString() ?? '',
    slug: json['slug']?.toString() ?? '',
    icon: json['icon'] as String?,
  );
}
