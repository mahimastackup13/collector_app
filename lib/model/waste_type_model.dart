class WasteTypeModel {
  final int? id;
  final String name;
  final String description;
  final bool isActive;

  WasteTypeModel({
    this.id,
    required this.name,
    required this.description,
    required this.isActive,
  });

  factory WasteTypeModel.fromJson(Map<String, dynamic> json) {
    return WasteTypeModel(
      id: json['id'] as int?,
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      isActive: json['is_active'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'description': description,
      'is_active': isActive,
    };
  }
}
