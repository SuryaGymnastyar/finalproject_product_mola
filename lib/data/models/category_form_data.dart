class CategoryFormData {
  const CategoryFormData({
    required this.name,
    required this.slug,
    required this.description,
    required this.isActive,
  });

  final String name;
  final String slug;
  final String description;
  final bool isActive;

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'slug': slug,
      'description': description,
      'is_active': isActive,
    };
  }

  Map<String, String> toFormFields() {
    return {
      'name': name,
      'slug': slug,
      'description': description,
      'is_active': isActive ? '1' : '0',
    };
  }
}
