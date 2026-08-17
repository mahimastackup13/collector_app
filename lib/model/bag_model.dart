class BagModel {
  final int? id;
  final String size;
  final double price;
  final String description;
  final bool isActive;

  BagModel({
    this.id,
    required this.size,
    required this.price,
    required this.description,
    required this.isActive,
  });

  factory BagModel.fromJson(Map<String, dynamic> json) {
    return BagModel(
      id: json['id'] as int?,
      size: json['size'] ?? '',
      price: double.tryParse(json['price'].toString()) ?? 0.0,
      description: json['description'] ?? '',
      isActive: json['is_active'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'size': size.toLowerCase(),
      'price': price.toStringAsFixed(2),
      'description': description,
      'is_active': isActive,
    };
  }
}
